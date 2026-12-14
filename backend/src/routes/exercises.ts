import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { pipeline } from "node:stream/promises";
import { FastifyInstance } from "fastify";
import { Prisma } from "@prisma/client";
import { z } from "zod";
import { prisma } from "../db";
import { UPLOADS_DIR } from "../app";

export const MUSCLE_GROUPS = [
  "chest",
  "back",
  "shoulders",
  "biceps",
  "triceps",
  "legs",
  "glutes",
  "core",
  "cardio",
  "full_body",
] as const;

const ALLOWED_MEDIA: Record<string, { ext: string; mediaType: "photo" | "gif" | "video" }> = {
  "image/jpeg": { ext: ".jpg", mediaType: "photo" },
  "image/png": { ext: ".png", mediaType: "photo" },
  "image/webp": { ext: ".webp", mediaType: "photo" },
  "image/heic": { ext: ".heic", mediaType: "photo" },
  "image/gif": { ext: ".gif", mediaType: "gif" },
  "video/mp4": { ext: ".mp4", mediaType: "video" },
  "video/quicktime": { ext: ".mov", mediaType: "video" },
  "video/webm": { ext: ".webm", mediaType: "video" },
};

const listQuery = z.object({
  search: z.string().trim().max(100).optional(),
  muscleGroup: z.enum(MUSCLE_GROUPS).optional(),
  favoritesOnly: z.enum(["true", "false"]).optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

const createExerciseSchema = z.object({
  name: z.string().trim().min(1, "Name is required").max(100),
  muscleGroup: z.enum(MUSCLE_GROUPS),
  instructions: z.string().trim().min(1, "Instructions are required").max(2000),
});

async function removeFileQuietly(filePath: string | null) {
  if (!filePath) return;
  try {
    await fs.promises.unlink(filePath);
  } catch {
    // ignore if already removed
  }
}

// built-in exercises (createdById = null) + the user's own custom ones
function visibleTo(userId: string): Prisma.ExerciseWhereInput {
  return { OR: [{ createdById: null }, { createdById: userId }] };
}

function withFavorites(userId: string) {
  return {
    favorites: { where: { userId }, select: { userId: true } },
  } as const;
}

type ExerciseRow = {
  id: string;
  name: string;
  muscleGroup: string;
  instructions: string;
  mediaUrl: string | null;
  mediaType: string | null;
  createdById: string | null;
  favorites: { userId: string }[];
};

function toDto(e: ExerciseRow) {
  return {
    id: e.id,
    name: e.name,
    muscleGroup: e.muscleGroup,
    instructions: e.instructions,
    mediaUrl: e.mediaUrl,
    mediaType: e.mediaType,
    isCustom: e.createdById !== null,
    isFavorite: e.favorites.length > 0,
  };
}

export async function exerciseRoutes(app: FastifyInstance) {
  app.addHook("onRequest", app.authenticate);

  app.get("/muscle-groups", async () => ({ items: MUSCLE_GROUPS }));

  app.post("/", async (req, reply) => {
    if (!req.isMultipart()) {
      return reply.code(415).send({ error: "Content-Type must be multipart/form-data" });
    }

    const fields: Record<string, string> = {};
    let savedFilePath: string | null = null;
    let mediaUrl: string | null = null;
    let mediaType: "photo" | "gif" | "video" | null = null;

    try {
      for await (const part of req.parts()) {
        if (part.type === "file") {
          const mediaInfo = ALLOWED_MEDIA[part.mimetype];
          if (!mediaInfo) {
            part.file.resume();
            await removeFileQuietly(savedFilePath);
            return reply.code(400).send({
              error: `Unsupported media type: ${part.mimetype}`,
            });
          }

          const filename = `${crypto.randomUUID()}${mediaInfo.ext}`;
          savedFilePath = path.join(UPLOADS_DIR, filename);

          await pipeline(part.file, fs.createWriteStream(savedFilePath));

          if (part.file.truncated) {
            await removeFileQuietly(savedFilePath);
            return reply.code(413).send({ error: "File exceeds 25 MB limit" });
          }

          mediaUrl = `/uploads/${filename}`;
          mediaType = mediaInfo.mediaType;
        } else {
          fields[part.fieldname] = String(part.value);
        }
      }
    } catch (err) {
      await removeFileQuietly(savedFilePath);
      req.log.error(err);
      return reply.code(500).send({ error: "Failed to process upload" });
    }

    const parsed = createExerciseSchema.safeParse({
      name: fields.name,
      muscleGroup: fields.muscleGroup?.toLowerCase(),
      instructions: fields.instructions,
    });

    if (!parsed.success) {
      await removeFileQuietly(savedFilePath);
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }

    const exercise = await prisma.exercise.create({
      data: {
        name: parsed.data.name,
        muscleGroup: parsed.data.muscleGroup,
        instructions: parsed.data.instructions,
        mediaUrl,
        mediaType,
        createdById: req.user.sub,
      },
      include: withFavorites(req.user.sub),
    });

    return reply.code(201).send(toDto(exercise));
  });

  app.get("/", async (req, reply) => {
    const parsed = listQuery.safeParse(req.query);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "Validation failed",
        details: parsed.error.flatten().fieldErrors,
      });
    }
    const { search, muscleGroup, favoritesOnly, page, limit } = parsed.data;
    const userId = req.user.sub;

    const filters: Prisma.ExerciseWhereInput[] = [visibleTo(userId)];
    if (search) filters.push({ name: { contains: search } });
    if (muscleGroup) filters.push({ muscleGroup });
    if (favoritesOnly === "true") filters.push({ favorites: { some: { userId } } });
    const where: Prisma.ExerciseWhereInput = { AND: filters };

    const [total, rows] = await prisma.$transaction([
      prisma.exercise.count({ where }),
      prisma.exercise.findMany({
        where,
        orderBy: { name: "asc" },
        skip: (page - 1) * limit,
        take: limit,
        include: withFavorites(userId),
      }),
    ]);

    return { items: rows.map(toDto), page, limit, total };
  });

  app.get("/:id", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    const exercise = await prisma.exercise.findFirst({
      where: { AND: [{ id }, visibleTo(userId)] },
      include: withFavorites(userId),
    });
    if (!exercise) return reply.code(404).send({ error: "Exercise not found" });

    const setLogs = await prisma.workoutSetLog.findMany({
      where: {
        exerciseId: id,
        session: { userId },
      },
      orderBy: [
        { session: { completedAt: "asc" } },
        { setNumber: "asc" },
      ],
      select: {
        weightKg: true,
        reps: true,
        session: { select: { completedAt: true } },
      },
    });

    const prHistory: { weightKg: number; reps: number; achievedAt: string }[] = [];
    let bestWeight = -1;
    let bestReps = -1;

    for (const log of setLogs) {
      const isNewPr =
        log.weightKg > bestWeight ||
        (log.weightKg === bestWeight && log.reps > bestReps);

      if (isNewPr) {
        bestWeight = log.weightKg;
        bestReps = log.reps;
        prHistory.push({
          weightKg: log.weightKg,
          reps: log.reps,
          achievedAt: log.session.completedAt.toISOString(),
        });
      }
    }

    const personalBest = prHistory.length > 0 ? prHistory[prHistory.length - 1] : null;

    return {
      ...toDto(exercise),
      personalBest,
      prHistory: prHistory.reverse(), // newest PR first
    };
  });

  app.put("/:id/favorite", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    const exercise = await prisma.exercise.findFirst({
      where: { AND: [{ id }, visibleTo(userId)] },
      select: { id: true },
    });
    if (!exercise) return reply.code(404).send({ error: "Exercise not found" });

    await prisma.favorite.upsert({
      where: { userId_exerciseId: { userId, exerciseId: id } },
      create: { userId, exerciseId: id },
      update: {},
    });
    return reply.code(204).send();
  });

  app.delete("/:id/favorite", async (req, reply) => {
    const { id } = req.params as { id: string };
    const userId = req.user.sub;

    await prisma.favorite.deleteMany({ where: { userId, exerciseId: id } });
    return reply.code(204).send();
  });
}