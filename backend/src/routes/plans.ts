import { FastifyInstance } from "fastify";
import { Prisma } from "@prisma/client";
import { z } from "zod";
import { prisma } from "../db";

export const WORKOUT_TYPES = ["strength", "cardio", "mobility", "hybrid"] as const;
const PLAN_TABS = ["my_plans", "favorites", "discover", "all"] as const;

const listQuerySchema = z.object({
  tab: z.enum(PLAN_TABS).default("my_plans"),
});

const planExerciseSchema = z.object({
  exerciseId: z.string().min(1, "exerciseId is required"),
  sets: z.number().int().min(1).max(20).default(3),
  reps: z.string().trim().min(1).max(30).default("10-12"),
  restSeconds: z.number().int().min(0).max(600).default(60),
});

const planBodySchema = z.object({
  name: z.string().trim().min(1, "Plan name is required").max(100),
  description: z.string().trim().max(500).nullable().optional(),
  workoutType: z.enum(WORKOUT_TYPES).default("strength"),
  daysPerWeek: z.number().int().min(1).max(7).default(3),
  estimatedMinutes: z.number().int().min(5).max(300).optional(),
  isActive: z.boolean().default(false),
  exercises: z.array(planExerciseSchema).min(1, "At least one exercise is required"),
});

function visibleTo(userId: string): Prisma.WorkoutPlanWhereInput {
  return { OR: [{ userId: null }, { userId }] };
}

function planInclude(userId: string) {
  return {
    favoritedBy: { where: { userId }, select: { userId: true } },
    exercises: {
      orderBy: { order: "asc" as const },
      include: {
        exercise: {
          select: {
            id: true,
            name: true,
            muscleGroup: true,
            instructions: true,
            mediaUrl: true,
            mediaType: true,
            createdById: true,
          },
        },
      },
    },
  };
}

type PlanRow = {
  id: string;
  userId: string | null;
  name: string;
  description: string | null;
  workoutType: string;
  daysPerWeek: number;
  estimatedMinutes: number;
  isActive: boolean;
  favoritedBy: { userId: string }[];
  exercises: {
    id: string;
    order: number;
    sets: number;
    reps: string;
    restSeconds: number;
    exercise: {
      id: string;
      name: string;
      muscleGroup: string;
      instructions: string;
      mediaUrl: string | null;
      mediaType: string | null;
      createdById: string | null;
    };
  }[];
};

function toPlanDto(plan: PlanRow) {
  const focusAreas = Array.from(
    new Set(plan.exercises.map((item) => item.exercise.muscleGroup))
  ).sort();

  return {
    id: plan.id,
    name: plan.name,
    description: plan.description,
    workoutType: plan.workoutType,
    daysPerWeek: plan.daysPerWeek,
    estimatedMinutes: plan.estimatedMinutes,
    focusAreas,
    isActive: plan.isActive,
    isTemplate: plan.userId === null,
    isFavorite: plan.favoritedBy.length > 0,
    exercises: plan.exercises.map((item) => ({
      id: item.id,
      order: item.order,
      sets: item.sets,
      reps: item.reps,
      restSeconds: item.restSeconds,
      exercise: {
        id: item.exercise.id,
        name: item.exercise.name,
        muscleGroup: item.exercise.muscleGroup,
        instructions: item.exercise.instructions,
        mediaUrl: item.exercise.mediaUrl,
        mediaType: item.exercise.mediaType,
        isCustom: item.exercise.createdById !== null,
      },
    })),
  };
}

async function validateExerciseIds(userId: string, exerciseIds: string[]) {
  const uniqueIds = Array.from(new Set(exerciseIds));
  const found = await prisma.exercise.findMany({
    where: {
      id: { in: uniqueIds },
      OR: [{ createdById: null }, { createdById: userId }],
    },
    select: { id: true },
  });
  return found.length === uniqueIds.length;
}

export async function planRoutes(app: FastifyInstance) {
  app.addHook("onRequest", app.authenticate);

  app.get("/", async (req, reply) => {
    const parsed = listQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const { tab } = parsed.data;

    let where: Prisma.WorkoutPlanWhereInput;
    if (tab === "my_plans") {
      where = { userId };
    } else if (tab === "discover") {
      where = { userId: null };
    } else if (tab === "favorites") {
      where = {
        AND: [visibleTo(userId), { favoritedBy: { some: { userId } } }],
      };
    } else {
      where = visibleTo(userId);
    }

    const rows = await prisma.workoutPlan.findMany({
      where,
      orderBy: [{ isActive: "desc" }, { createdAt: "desc" }],
      include: planInclude(userId),
    });

    return { items: rows.map(toPlanDto) };
  });

  app.get("/templates", async (req) => {
    const userId = req.user.sub;
    const rows = await prisma.workoutPlan.findMany({
      where: { userId: null },
      orderBy: { name: "asc" },
      include: planInclude(userId),
    });
    return { items: rows.map(toPlanDto) };
  });

  app.get("/favorites", async (req) => {
    const userId = req.user.sub;
    const rows = await prisma.workoutPlan.findMany({
      where: {
        AND: [visibleTo(userId), { favoritedBy: { some: { userId } } }],
      },
      orderBy: { createdAt: "desc" },
      include: planInclude(userId),
    });
    return { items: rows.map(toPlanDto) };
  });

  app.get("/:id", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    const plan = await prisma.workoutPlan.findFirst({
      where: { AND: [{ id }, visibleTo(userId)] },
      include: planInclude(userId),
    });
    if (!plan) return reply.code(404).send({ error: "Workout plan not found" });

    return toPlanDto(plan);
  });

  app.put("/:id/favorite", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    const plan = await prisma.workoutPlan.findFirst({
      where: { AND: [{ id }, visibleTo(userId)] },
      select: { id: true },
    });
    if (!plan) return reply.code(404).send({ error: "Workout plan not found" });

    await prisma.favoritePlan.upsert({
      where: { userId_planId: { userId, planId: id } },
      create: { userId, planId: id },
      update: {},
    });
    return reply.code(204).send();
  });

  app.delete("/:id/favorite", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    await prisma.favoritePlan.deleteMany({ where: { userId, planId: id } });
    return reply.code(204).send();
  });

  app.post("/", async (req, reply) => {
    const parsed = planBodySchema.safeParse(req.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const { name, description, workoutType, daysPerWeek, isActive, exercises } = parsed.data;

    const allValid = await validateExerciseIds(
      userId,
      exercises.map((e) => e.exerciseId)
    );
    if (!allValid) {
      return reply.code(400).send({ error: "One or more exercises were not found" });
    }

    const totalSets = exercises.reduce((sum, e) => sum + e.sets, 0);
    const estimatedMinutes = parsed.data.estimatedMinutes ?? Math.max(15, totalSets * 4);

    const created = await prisma.$transaction(async (tx) => {
      if (isActive) {
        await tx.workoutPlan.updateMany({
          where: { userId, isActive: true },
          data: { isActive: false },
        });
      }

      return tx.workoutPlan.create({
        data: {
          userId,
          name,
          description: description ?? null,
          workoutType,
          daysPerWeek,
          estimatedMinutes,
          isActive,
          exercises: {
            create: exercises.map((e, index) => ({
              exerciseId: e.exerciseId,
              order: index,
              sets: e.sets,
              reps: e.reps,
              restSeconds: e.restSeconds,
            })),
          },
        },
        include: planInclude(userId),
      });
    });

    return reply.code(201).send(toPlanDto(created));
  });

  app.put("/:id", async (req, reply) => {
    const { id } = req.params as { id: string };
    const parsed = planBodySchema.safeParse(req.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const existing = await prisma.workoutPlan.findFirst({
      where: { id, userId },
      select: { id: true },
    });
    if (!existing) {
      return reply.code(404).send({ error: "Workout plan not found" });
    }

    const { name, description, workoutType, daysPerWeek, isActive, exercises } = parsed.data;

    const allValid = await validateExerciseIds(
      userId,
      exercises.map((e) => e.exerciseId)
    );
    if (!allValid) {
      return reply.code(400).send({ error: "One or more exercises were not found" });
    }

    const totalSets = exercises.reduce((sum, e) => sum + e.sets, 0);
    const estimatedMinutes = parsed.data.estimatedMinutes ?? Math.max(15, totalSets * 4);

    const updated = await prisma.$transaction(async (tx) => {
      if (isActive) {
        await tx.workoutPlan.updateMany({
          where: { userId, isActive: true, NOT: { id } },
          data: { isActive: false },
        });
      }

      await tx.workoutPlanExercise.deleteMany({ where: { planId: id } });

      return tx.workoutPlan.update({
        where: { id },
        data: {
          name,
          description: description ?? null,
          workoutType,
          daysPerWeek,
          estimatedMinutes,
          isActive,
          exercises: {
            create: exercises.map((e, index) => ({
              exerciseId: e.exerciseId,
              order: index,
              sets: e.sets,
              reps: e.reps,
              restSeconds: e.restSeconds,
            })),
          },
        },
        include: planInclude(userId),
      });
    });

    return toPlanDto(updated);
  });
}