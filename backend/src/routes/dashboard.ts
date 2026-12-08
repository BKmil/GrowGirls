import { FastifyInstance } from "fastify";
import { z } from "zod";
import { prisma } from "../db";

const querySchema = z.object({
  date: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, "Use format YYYY-MM-DD")
    .optional(),
});

function getWeekBounds(dateStr: string) {
  const date = new Date(dateStr + "T00:00:00.000Z");
  // Monday as start of week (0 = Mon ... 6 = Sun)
  const dayOffset = (date.getUTCDay() + 6) % 7;
  const weekStart = new Date(date);
  weekStart.setUTCDate(date.getUTCDate() - dayOffset);

  const weekEnd = new Date(weekStart);
  weekEnd.setUTCDate(weekStart.getUTCDate() + 7);

  return { weekStart, weekEnd };
}

export async function dashboardRoutes(app: FastifyInstance) {
  app.addHook("onRequest", app.authenticate);

  app.get("/", async (req, reply) => {
    const parsed = querySchema.safeParse(req.query);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const todayStr = parsed.data.date ?? new Date().toISOString().slice(0, 10);
    const { weekStart, weekEnd } = getWeekBounds(todayStr);

    const [user, scheduledToday, weekSessions, recentSessions] = await prisma.$transaction([
      prisma.user.findUnique({
        where: { id: userId },
        select: { id: true, email: true, name: true },
      }),
      prisma.scheduledWorkout.findFirst({
        where: { userId, date: todayStr },
        orderBy: [{ isCompleted: "asc" }, { createdAt: "asc" }],
        include: {
          plan: {
            select: {
              id: true,
              name: true,
              description: true,
              workoutType: true,
              estimatedMinutes: true,
              _count: { select: { exercises: true } },
            },
          },
        },
      }),
      prisma.workoutSession.findMany({
        where: {
          userId,
          completedAt: { gte: weekStart, lt: weekEnd },
        },
        select: { durationMinutes: true, totalVolumeKg: true },
      }),
      prisma.workoutSession.findMany({
        where: { userId },
        orderBy: { completedAt: "desc" },
        take: 3,
        select: {
          id: true,
          planName: true,
          workoutType: true,
          completedAt: true,
          durationMinutes: true,
          totalSets: true,
          totalVolumeKg: true,
        },
      }),
    ]);

    if (!user) return reply.code(404).send({ error: "User not found" });

    const weeklyWorkouts = weekSessions.length;
    const weeklyMinutes = weekSessions.reduce((sum, s) => sum + s.durationMinutes, 0);
    const weeklyVolumeKg = Math.round(
      weekSessions.reduce((sum, s) => sum + s.totalVolumeKg, 0)
    );

    return {
      date: todayStr,
      profile: {
        id: user.id,
        email: user.email,
        name: user.name,
      },
      todaysWorkout: scheduledToday
        ? {
            scheduleId: scheduledToday.id,
            timeLabel: scheduledToday.timeLabel,
            isCompleted: scheduledToday.isCompleted,
            plan: {
              id: scheduledToday.plan.id,
              name: scheduledToday.plan.name,
              description: scheduledToday.plan.description,
              workoutType: scheduledToday.plan.workoutType,
              estimatedMinutes: scheduledToday.plan.estimatedMinutes,
              exerciseCount: scheduledToday.plan._count.exercises,
            },
          }
        : null,
      weeklyGoals: {
        workouts: { current: weeklyWorkouts, target: 5 },
        minutes: { current: weeklyMinutes, target: 220 },
        volumeKg: { current: weeklyVolumeKg, target: 5000 },
      },
      recentHistory: recentSessions.map((s) => ({
        id: s.id,
        planName: s.planName,
        workoutType: s.workoutType,
        completedAt: s.completedAt.toISOString(),
        durationMinutes: s.durationMinutes,
        totalSets: s.totalSets,
        totalVolumeKg: s.totalVolumeKg,
      })),
    };
  });
}