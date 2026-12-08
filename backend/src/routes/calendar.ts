import { FastifyInstance } from "fastify";
import { z } from "zod";
import { prisma } from "../db";

const dateString = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, "Use format YYYY-MM-DD")
  .refine((s) => !Number.isNaN(Date.parse(s + "T00:00:00.000Z")), "Invalid calendar date");

const calendarQuerySchema = z.object({
  month: z
    .string()
    .regex(/^\d{4}-\d{2}$/, "Use format YYYY-MM")
    .optional(),
});

const scheduleBodySchema = z.object({
  date: dateString,
  planId: z.string().min(1, "planId is required"),
  timeLabel: z.string().trim().max(30).nullable().optional(),
});

const updateScheduleSchema = z
  .object({
    isCompleted: z.boolean().optional(),
    timeLabel: z.string().trim().max(30).nullable().optional(),
  })
  .strict();

const periodBodySchema = z.object({
  date: dateString,
});

const scheduleInclude = {
  plan: {
    select: {
      id: true,
      name: true,
      description: true,
      workoutType: true,
      daysPerWeek: true,
      estimatedMinutes: true,
      isActive: true,
      _count: { select: { exercises: true } },
    },
  },
};

type ScheduleRow = {
  id: string;
  date: string;
  timeLabel: string | null;
  isCompleted: boolean;
  plan: {
    id: string;
    name: string;
    description: string | null;
    workoutType: string;
    daysPerWeek: number;
    estimatedMinutes: number;
    isActive: boolean;
    _count: { exercises: number };
  };
};

function toScheduleDto(row: ScheduleRow) {
  return {
    id: row.id,
    date: row.date,
    timeLabel: row.timeLabel,
    isCompleted: row.isCompleted,
    plan: {
      id: row.plan.id,
      name: row.plan.name,
      description: row.plan.description,
      workoutType: row.plan.workoutType,
      daysPerWeek: row.plan.daysPerWeek,
      estimatedMinutes: row.plan.estimatedMinutes,
      exerciseCount: row.plan._count.exercises,
      isActive: row.plan.isActive,
    },
  };
}

export async function calendarRoutes(app: FastifyInstance) {
  app.addHook("onRequest", app.authenticate);

  // Fetch period days and scheduled workouts (optionally filtered by ?month=YYYY-MM)
  app.get("/", async (req, reply) => {
    const parsed = calendarQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const { month } = parsed.data;
    const dateFilter = month ? { startsWith: `${month}-` } : undefined;

    const [periodRows, scheduleRows] = await prisma.$transaction([
      prisma.periodDay.findMany({
        where: { userId, ...(dateFilter ? { date: dateFilter } : {}) },
        orderBy: { date: "asc" },
        select: { date: true },
      }),
      prisma.scheduledWorkout.findMany({
        where: { userId, ...(dateFilter ? { date: dateFilter } : {}) },
        orderBy: [{ date: "asc" }, { createdAt: "asc" }],
        include: scheduleInclude,
      }),
    ]);

    return {
      periodDays: periodRows.map((p) => p.date),
      scheduledWorkouts: scheduleRows.map(toScheduleDto),
    };
  });

  // Book a workout plan on a specific date (#19)
  app.post("/schedule", async (req, reply) => {
    const parsed = scheduleBodySchema.safeParse(req.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const { date, planId, timeLabel } = parsed.data;

    const plan = await prisma.workoutPlan.findFirst({
      where: { id: planId, OR: [{ userId: null }, { userId }] },
      select: { id: true },
    });
    if (!plan) {
      return reply.code(404).send({ error: "Workout plan not found" });
    }

    const created = await prisma.scheduledWorkout.create({
      data: {
        userId,
        planId,
        date,
        timeLabel: timeLabel ?? null,
      },
      include: scheduleInclude,
    });

    return reply.code(201).send(toScheduleDto(created));
  });

  // Toggle completion or update timeLabel
  app.patch("/schedule/:id", async (req, reply) => {
    const { id } = req.params as { id: string };
    const parsed = updateScheduleSchema.safeParse(req.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const existing = await prisma.scheduledWorkout.findFirst({
      where: { id, userId },
      select: { id: true },
    });
    if (!existing) {
      return reply.code(404).send({ error: "Scheduled workout not found" });
    }

    const updated = await prisma.scheduledWorkout.update({
      where: { id },
      data: parsed.data,
      include: scheduleInclude,
    });

    return toScheduleDto(updated);
  });

  // Remove a scheduled workout
  app.delete("/schedule/:id", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    await prisma.scheduledWorkout.deleteMany({ where: { id, userId } });
    return reply.code(204).send();
  });

  // Mark a period day (#26)
  app.post("/period", async (req, reply) => {
    const parsed = periodBodySchema.safeParse(req.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const { date } = parsed.data;

    await prisma.periodDay.upsert({
      where: { userId_date: { userId, date } },
      create: { userId, date },
      update: {},
    });

    return reply.code(204).send();
  });

  // Unmark a period day (#26)
  app.delete("/period/:date", async (req, reply) => {
    const { date } = req.params as { date: string };
    const parsed = dateString.safeParse(date);
    if (!parsed.success) {
      return reply.code(400).send({ error: "Invalid date format, use YYYY-MM-DD" });
    }

    const userId = req.user.sub;
    await prisma.periodDay.deleteMany({ where: { userId, date: parsed.data } });
    return reply.code(204).send();
  });
}