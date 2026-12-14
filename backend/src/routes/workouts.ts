import { FastifyInstance } from "fastify";
import { Prisma } from "@prisma/client";
import { z } from "zod";
import { prisma } from "../db";
import { WORKOUT_TYPES } from "./plans";

const listHistoryQuery = z.object({
  workoutType: z.enum(WORKOUT_TYPES).optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

const sessionInclude = {
  sets: {
    orderBy: { setNumber: "asc" as const },
    include: {
      exercise: {
        select: { id: true, name: true, muscleGroup: true },
      },
    },
  },
};

const setInputSchema = z.object({
  weightKg: z.number().min(0).max(1000).default(0),
  reps: z.number().int().min(1).max(1000),
});

const exerciseLogSchema = z.object({
  exerciseId: z.string().min(1, "exerciseId is required"),
  sets: z.array(setInputSchema).min(1, "At least one set is required"),
});

const createWorkoutSchema = z.object({
  planId: z.string().min(1).nullable().optional(),
  planName: z.string().trim().min(1).max(100).optional(),
  workoutType: z.enum(WORKOUT_TYPES).optional(),
  durationMinutes: z.number().int().min(1).max(600),
  completedAt: z.string().datetime().optional(),
  exercises: z.array(exerciseLogSchema).min(1, "At least one exercise is required"),
});

type SessionWithSets = {
  id: string;
  planId: string | null;
  planName: string;
  workoutType: string;
  durationMinutes: number;
  totalVolumeKg: number;
  totalSets: number;
  completedAt: Date;
  sets: {
    id: string;
    exerciseId: string;
    setNumber: number;
    weightKg: number;
    reps: number;
    exercise: {
      id: string;
      name: string;
      muscleGroup: string;
    };
  }[];
};

export function toSessionDto(session: SessionWithSets) {
  const grouped = new Map<
    string,
    {
      exerciseId: string;
      exerciseName: string;
      muscleGroup: string;
      setsCompleted: number;
      bestWeightKg: number;
      bestReps: number;
    }
  >();

  for (const s of session.sets) {
    const existing = grouped.get(s.exerciseId);
    if (!existing) {
      grouped.set(s.exerciseId, {
        exerciseId: s.exerciseId,
        exerciseName: s.exercise.name,
        muscleGroup: s.exercise.muscleGroup,
        setsCompleted: 1,
        bestWeightKg: s.weightKg,
        bestReps: s.reps,
      });
    } else {
      existing.setsCompleted += 1;
      if (
        s.weightKg > existing.bestWeightKg ||
        (s.weightKg === existing.bestWeightKg && s.reps > existing.bestReps)
      ) {
        existing.bestWeightKg = s.weightKg;
        existing.bestReps = s.reps;
      }
    }
  }

  const exercisesSummary = Array.from(grouped.values()).map((item) => ({
    id: item.exerciseId,
    exerciseName: item.exerciseName,
    muscleGroup: item.muscleGroup,
    setsCompleted: item.setsCompleted,
    topSetSummary:
      item.bestWeightKg > 0
        ? `${item.bestWeightKg} kg × ${item.bestReps} reps`
        : `${item.bestReps} reps`,
  }));

  return {
    id: session.id,
    planId: session.planId,
    planName: session.planName,
    workoutType: session.workoutType,
    completedAt: session.completedAt.toISOString(),
    durationMinutes: session.durationMinutes,
    totalVolumeKg: session.totalVolumeKg,
    totalSets: session.totalSets,
    exercisesSummary,
  };
}

export async function workoutRoutes(app: FastifyInstance) {
  app.addHook("onRequest", app.authenticate);
  
  app.get("/", async (req, reply) => {
    const parsed = listHistoryQuery.safeParse(req.query);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const { workoutType, page, limit } = parsed.data;
    const userId = req.user.sub;

    const where: Prisma.WorkoutSessionWhereInput = {
      userId,
      ...(workoutType ? { workoutType } : {}),
    };

    const [total, rows] = await prisma.$transaction([
      prisma.workoutSession.count({ where }),
      prisma.workoutSession.findMany({
        where,
        orderBy: { completedAt: "desc" },
        skip: (page - 1) * limit,
        take: limit,
        include: sessionInclude,
      }),
    ]);

    return { items: rows.map(toSessionDto), page, limit, total };
  });

  app.get("/:id", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    const session = await prisma.workoutSession.findFirst({
      where: { id, userId },
      include: sessionInclude,
    });
    if (!session) {
      return reply.code(404).send({ error: "Workout session not found" });
    }

    return toSessionDto(session);
  });

  app.post("/", async (req, reply) => {
    const parsed = createWorkoutSchema.safeParse(req.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const { planId, durationMinutes, completedAt, exercises } = parsed.data;

    let resolvedPlanName = parsed.data.planName;
    let resolvedWorkoutType = parsed.data.workoutType;

    if (planId) {
      const plan = await prisma.workoutPlan.findFirst({
        where: { id: planId, OR: [{ userId: null }, { userId }] },
        select: { id: true, name: true, workoutType: true },
      });
      if (!plan) {
        return reply.code(404).send({ error: "Workout plan not found" });
      }
      resolvedPlanName ??= plan.name;
      resolvedWorkoutType ??= plan.workoutType as (typeof WORKOUT_TYPES)[number];
    }

    const uniqueExerciseIds = Array.from(new Set(exercises.map((e) => e.exerciseId)));
    const foundExercises = await prisma.exercise.findMany({
      where: {
        id: { in: uniqueExerciseIds },
        OR: [{ createdById: null }, { createdById: userId }],
      },
      select: { id: true },
    });
    if (foundExercises.length !== uniqueExerciseIds.length) {
      return reply.code(400).send({ error: "One or more exercises were not found" });
    }

    const flatSets: {
      exerciseId: string;
      setNumber: number;
      weightKg: number;
      reps: number;
    }[] = [];

    let totalVolumeKg = 0;
    for (const ex of exercises) {
      ex.sets.forEach((s, index) => {
        flatSets.push({
          exerciseId: ex.exerciseId,
          setNumber: index + 1,
          weightKg: s.weightKg,
          reps: s.reps,
        });
        totalVolumeKg += s.weightKg * s.reps;
      });
    }

    const session = await prisma.workoutSession.create({
      data: {
        userId,
        planId: planId ?? null,
        planName: resolvedPlanName ?? "Quick Workout",
        workoutType: resolvedWorkoutType ?? "strength",
        durationMinutes,
        totalVolumeKg: Math.round(totalVolumeKg * 100) / 100,
        totalSets: flatSets.length,
        completedAt: completedAt ? new Date(completedAt) : new Date(),
        sets: { create: flatSets },
      },
      include: {
        sets: {
          orderBy: { setNumber: "asc" },
          include: {
            exercise: {
              select: { id: true, name: true, muscleGroup: true },
            },
          },
        },
      },
    });

    return reply.code(201).send(toSessionDto(session));
  });
}