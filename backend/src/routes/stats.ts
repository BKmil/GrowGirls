import { FastifyInstance } from "fastify";
import { z } from "zod";
import { prisma } from "../db";

const statsQuerySchema = z.object({
  range: z.enum(["week", "month", "year"]).default("month"),
});

function calcDeltaPercent(current: number, previous: number): number {
  if (previous === 0) return current > 0 ? 100 : 0;
  return Math.round(((current - previous) / previous) * 100);
}

function getPeriodBounds(range: "week" | "month" | "year", now: Date) {
  const year = now.getUTCFullYear();
  const month = now.getUTCMonth();

  if (range === "week") {
    const todayUtc = new Date(Date.UTC(year, month, now.getUTCDate()));
    const dayOffset = (todayUtc.getUTCDay() + 6) % 7; // Monday = 0
    const start = new Date(todayUtc);
    start.setUTCDate(todayUtc.getUTCDate() - dayOffset);

    const end = new Date(start);
    end.setUTCDate(start.getUTCDate() + 7);

    const prevStart = new Date(start);
    prevStart.setUTCDate(start.getUTCDate() - 7);

    return {
      start,
      end,
      prevStart,
      prevEnd: start,
      bucketCount: 7,
      bucketIndex: (d: Date) => Math.floor((d.getTime() - start.getTime()) / 86_400_000),
    };
  }

  if (range === "month") {
    const start = new Date(Date.UTC(year, month, 1));
    const end = new Date(Date.UTC(year, month + 1, 1));
    const prevStart = new Date(Date.UTC(year, month - 1, 1));
    const daysInMonth = Math.round((end.getTime() - start.getTime()) / 86_400_000);

    return {
      start,
      end,
      prevStart,
      prevEnd: start,
      bucketCount: daysInMonth,
      bucketIndex: (d: Date) => d.getUTCDate() - 1,
    };
  }

  // year
  const start = new Date(Date.UTC(year, 0, 1));
  const end = new Date(Date.UTC(year + 1, 0, 1));
  const prevStart = new Date(Date.UTC(year - 1, 0, 1));

  return {
    start,
    end,
    prevStart,
    prevEnd: start,
    bucketCount: 12,
    bucketIndex: (d: Date) => d.getUTCMonth(),
  };
}

export async function statsRoutes(app: FastifyInstance) {
  app.addHook("onRequest", app.authenticate);

  app.get("/", async (req, reply) => {
    const parsed = statsQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const userId = req.user.sub;
    const { range } = parsed.data;
    const { start, end, prevStart, prevEnd, bucketCount, bucketIndex } = getPeriodBounds(
      range,
      new Date()
    );

    const [currentSessions, previousSessions] = await prisma.$transaction([
      prisma.workoutSession.findMany({
        where: { userId, completedAt: { gte: start, lt: end } },
        select: {
          completedAt: true,
          durationMinutes: true,
          totalVolumeKg: true,
          sets: {
            select: {
              weightKg: true,
              reps: true,
              exercise: { select: { muscleGroup: true } },
            },
          },
        },
      }),
      prisma.workoutSession.findMany({
        where: { userId, completedAt: { gte: prevStart, lt: prevEnd } },
        select: {
          durationMinutes: true,
          totalVolumeKg: true,
        },
      }),
    ]);

    const volumeSeries = Array<number>(bucketCount).fill(0);
    const durationSeries = Array<number>(bucketCount).fill(0);
    const workoutsSeries = Array<number>(bucketCount).fill(0);

    const muscleVolume = new Map<string, number>();
    const muscleSets = new Map<string, number>();

    let totalVolumeKg = 0;
    let totalDurationMinutes = 0;

    for (const session of currentSessions) {
      totalVolumeKg += session.totalVolumeKg;
      totalDurationMinutes += session.durationMinutes;

      const idx = bucketIndex(session.completedAt);
      if (idx >= 0 && idx < bucketCount) {
        volumeSeries[idx] += session.totalVolumeKg;
        durationSeries[idx] += session.durationMinutes;
        workoutsSeries[idx] += 1;
      }

      for (const set of session.sets) {
        const group = set.exercise.muscleGroup;
        const setVolume = set.weightKg * set.reps;
        muscleVolume.set(group, (muscleVolume.get(group) ?? 0) + setVolume);
        muscleSets.set(group, (muscleSets.get(group) ?? 0) + 1);
      }
    }

    const totalWorkouts = currentSessions.length;
    const prevVolumeKg = previousSessions.reduce((sum, s) => sum + s.totalVolumeKg, 0);
    const prevDurationMinutes = previousSessions.reduce((sum, s) => sum + s.durationMinutes, 0);
    const prevWorkouts = previousSessions.length;

    // Use volume distribution if weighted sets exist; otherwise fall back to set count
    const totalMuscleVolume = Array.from(muscleVolume.values()).reduce((a, b) => a + b, 0);
    const sourceMap = totalMuscleVolume > 0 ? muscleVolume : muscleSets;
    const sourceTotal = Array.from(sourceMap.values()).reduce((a, b) => a + b, 0);

    const muscleBalance = Array.from(sourceMap.entries())
      .map(([name, value]) => ({
        name,
        percentage: sourceTotal > 0 ? Math.round((value / sourceTotal) * 100) : 0,
      }))
      .sort((a, b) => b.percentage - a.percentage);

    return {
      range,
      totalVolumeKg: Math.round(totalVolumeKg),
      volumeDeltaPercent: calcDeltaPercent(totalVolumeKg, prevVolumeKg),
      volumeSeries: volumeSeries.map((v) => Math.round(v)),
      totalDurationMinutes,
      durationDeltaPercent: calcDeltaPercent(totalDurationMinutes, prevDurationMinutes),
      durationSeries,
      totalWorkouts,
      workoutsDeltaPercent: calcDeltaPercent(totalWorkouts, prevWorkouts),
      workoutsSeries,
      muscleBalance,
    };
  });
}