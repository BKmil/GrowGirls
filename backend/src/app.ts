import fs from "node:fs";
import path from "node:path";
import Fastify, { FastifyReply, FastifyRequest } from "fastify";
import cors from "@fastify/cors";
import jwt from "@fastify/jwt";
import multipart from "@fastify/multipart";
import fastifyStatic from "@fastify/static";
import { prisma } from "./db";
import { authRoutes } from "./routes/auth";
import { profileRoutes } from "./routes/profile";
import { exerciseRoutes } from "./routes/exercises";
import { planRoutes } from "./routes/plans";
import { workoutRoutes } from "./routes/workouts";
import { calendarRoutes } from "./routes/calendar";
import { dashboardRoutes } from "./routes/dashboard";
import { statsRoutes } from "./routes/stats";

export const UPLOADS_DIR = path.resolve(__dirname, "..", "uploads");

declare module "fastify" {
  interface FastifyInstance {
    authenticate: (req: FastifyRequest, reply: FastifyReply) => Promise<unknown>;
  }
}

declare module "@fastify/jwt" {
  interface FastifyJWT {
    payload: { sub: string; ver: number };
    user: { sub: string; ver: number };
  }
}

export function buildApp() {
  const secret = process.env.JWT_SECRET;
  if (!secret) throw new Error("JWT_SECRET is not set in .env");

  fs.mkdirSync(UPLOADS_DIR, { recursive: true });

  const app = Fastify({ logger: true });

  app.register(cors, { origin: true });
  app.register(jwt, { secret, sign: { expiresIn: "7d" } });
  app.register(multipart, {
    limits: {
      files: 1,
      fileSize: 25 * 1024 * 1024, // 25 MB
    },
  });
  app.register(fastifyStatic, {
    root: UPLOADS_DIR,
    prefix: "/uploads/",
  });

  app.decorate("authenticate", async (req: FastifyRequest, reply: FastifyReply) => {
    try {
      await req.jwtVerify();
    } catch {
      return reply.code(401).send({ error: "Unauthorized" });
    }
    const user = await prisma.user.findUnique({
      where: { id: req.user.sub },
      select: { tokenVersion: true },
    });
    if (!user || user.tokenVersion !== req.user.ver) {
      return reply.code(401).send({ error: "Unauthorized" });
    }
  });

  app.get("/health", async () => ({ status: "ok" }));
  app.register(authRoutes, { prefix: "/auth" });
  app.register(profileRoutes, { prefix: "/profile" });
  app.register(exerciseRoutes, { prefix: "/exercises" });
  app.register(planRoutes, { prefix: "/plans" });
  app.register(workoutRoutes, { prefix: "/workouts" });
  app.register(calendarRoutes, { prefix: "/calendar" });
  app.register(dashboardRoutes, { prefix: "/dashboard" });
  app.register(statsRoutes, { prefix: "/stats" });

  return app;
}


