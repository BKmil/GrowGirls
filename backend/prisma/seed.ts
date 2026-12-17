import { PrismaClient } from "@prisma/client";

const prisma = new PrismaClient();

const exercises = [
  { name: "Barbell Bench Press", muscleGroup: "chest", instructions: "Lie on a bench, lower the bar to mid-chest under control, then press it up until your arms are straight. Keep your feet planted and shoulder blades pulled together." },
  { name: "Push-Up", muscleGroup: "chest", instructions: "Hands slightly wider than shoulders, body in a straight line. Lower your chest to just above the floor, then push back up." },
  { name: "Incline Dumbbell Press", muscleGroup: "chest", instructions: "On an incline bench, press the dumbbells up from shoulder height until your arms are straight, then lower slowly." },
  { name: "Pull-Up", muscleGroup: "back", instructions: "Hang from a bar with an overhand grip. Pull until your chin passes the bar, then lower with control." },
  { name: "Bent-Over Row", muscleGroup: "back", instructions: "Hinge at the hips with a flat back. Pull the weight toward your lower ribs, squeeze your shoulder blades, then lower." },
  { name: "Lat Pulldown", muscleGroup: "back", instructions: "Sit with thighs under the pad. Pull the bar to your upper chest while leaning back slightly, then let it rise slowly." },
  { name: "Overhead Press", muscleGroup: "shoulders", instructions: "Hold the weight at shoulder height. Press straight overhead until your arms are straight, keeping your core tight." },
  { name: "Lateral Raise", muscleGroup: "shoulders", instructions: "With a dumbbell in each hand, raise your arms out to the sides up to shoulder height, then lower slowly." },
  { name: "Dumbbell Curl", muscleGroup: "biceps", instructions: "Keep your elbows at your sides. Curl the dumbbells up to shoulder height, then lower without swinging." },
  { name: "Hammer Curl", muscleGroup: "biceps", instructions: "Hold the dumbbells with palms facing each other. Curl up and lower slowly, keeping your elbows still." },
  { name: "Triceps Dips", muscleGroup: "triceps", instructions: "Support yourself on parallel bars or a bench. Lower until your elbows reach about 90 degrees, then press back up." },
  { name: "Triceps Pushdown", muscleGroup: "triceps", instructions: "At a cable stack, keep your elbows pinned to your sides and push the handle down until your arms are straight." },
  { name: "Back Squat", muscleGroup: "legs", instructions: "Bar on your upper back. Sit down and back until your thighs are at least parallel to the floor, then stand up, knees tracking over toes." },
  { name: "Lunge", muscleGroup: "legs", instructions: "Step forward and lower until both knees are at about 90 degrees, then push through the front foot to return." },
  { name: "Leg Press", muscleGroup: "legs", instructions: "Feet shoulder-width on the platform. Lower the sled until your knees reach about 90 degrees, then press without locking out." },
  { name: "Romanian Deadlift", muscleGroup: "legs", instructions: "With soft knees, push your hips back and slide the weight down your thighs until you feel a hamstring stretch, then drive your hips forward." },
  { name: "Hip Thrust", muscleGroup: "glutes", instructions: "Upper back on a bench, weight on your hips. Drive your hips up until your body forms a straight line, squeeze, then lower." },
  { name: "Glute Bridge", muscleGroup: "glutes", instructions: "Lie on your back with knees bent. Lift your hips by squeezing your glutes, hold briefly, then lower." },
  { name: "Plank", muscleGroup: "core", instructions: "On your forearms and toes, keep your body in a straight line and your core tight. Hold without letting your hips sag." },
  { name: "Crunch", muscleGroup: "core", instructions: "Lie on your back with knees bent. Curl your shoulders off the floor using your abs, then lower slowly." },
  { name: "Russian Twist", muscleGroup: "core", instructions: "Sit leaning back with feet lifted. Rotate your torso side to side, moving your shoulders rather than just your arms." },
  { name: "Jump Rope", muscleGroup: "cardio", instructions: "Turn the rope with your wrists and hop lightly on the balls of your feet. Keep a steady rhythm." },
  { name: "Running", muscleGroup: "cardio", instructions: "Run at a steady pace with relaxed shoulders and a short, quick stride. Warm up first." },
  { name: "Burpee", muscleGroup: "full_body", instructions: "Squat down, kick your feet back into a plank, do a push-up, jump your feet in, then jump up with arms overhead." },
  { name: "Kettlebell Swing", muscleGroup: "full_body", instructions: "Hinge at the hips and swing the kettlebell back, then snap your hips forward to swing it to chest height. Power comes from the hips, not the arms." },
];

const templates = [
  {
    name: "Hourglass Glute Builder",
    description: "4-week progressive glute & hamstring specialization.",
    workoutType: "strength",
    daysPerWeek: 3,
    estimatedMinutes: 50,
    exercises: [
      { name: "Hip Thrust", sets: 4, reps: "10-12", restSeconds: 90 },
      { name: "Romanian Deadlift", sets: 3, reps: "12", restSeconds: 90 },
      { name: "Glute Bridge", sets: 3, reps: "15", restSeconds: 60 },
      { name: "Lunge", sets: 3, reps: "12 / leg", restSeconds: 60 },
    ],
  },
  {
    name: "Full Body Sculpt",
    description: "Balanced full-body strength and metabolic conditioning.",
    workoutType: "hybrid",
    daysPerWeek: 3,
    estimatedMinutes: 45,
    exercises: [
      { name: "Back Squat", sets: 4, reps: "10", restSeconds: 90 },
      { name: "Push-Up", sets: 3, reps: "12-15", restSeconds: 60 },
      { name: "Bent-Over Row", sets: 3, reps: "12", restSeconds: 60 },
      { name: "Kettlebell Swing", sets: 3, reps: "20", restSeconds: 60 },
      { name: "Plank", sets: 3, reps: "60 sec", restSeconds: 45 },
    ],
  },
  {
    name: "Upper Body Glow",
    description: "Sculpting session for back, shoulders, and arms.",
    workoutType: "strength",
    daysPerWeek: 2,
    estimatedMinutes: 40,
    exercises: [
      { name: "Lat Pulldown", sets: 4, reps: "12", restSeconds: 60 },
      { name: "Overhead Press", sets: 3, reps: "8-10", restSeconds: 75 },
      { name: "Lateral Raise", sets: 3, reps: "15", restSeconds: 45 },
      { name: "Dumbbell Curl", sets: 3, reps: "12", restSeconds: 45 },
      { name: "Triceps Pushdown", sets: 3, reps: "15", restSeconds: 45 },
    ],
  },
];

function gifPath(name: string) {
  const slug = name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/(^-|-$)/g, "");
  return `/uploads/exercises/${slug}.gif`;
}

async function main() {
  let created = 0;
  let updated = 0;

  for (const e of exercises) {
    const mediaUrl = gifPath(e.name);
    const mediaType = "gif";

    const existing = await prisma.exercise.findFirst({
      where: { name: e.name, createdById: null },
    });

    if (!existing) {
      await prisma.exercise.create({
        data: { ...e, mediaUrl, mediaType },
      });
      created++;
    } else if (existing.mediaUrl !== mediaUrl || existing.mediaType !== mediaType) {
      await prisma.exercise.update({
        where: { id: existing.id },
        data: { mediaUrl, mediaType },
      });
      updated++;
    }
  }

  let createdPlans = 0;
  for (const t of templates) {
    const existing = await prisma.workoutPlan.findFirst({
      where: { name: t.name, userId: null },
    });
    if (existing) continue;

    const matched = await prisma.exercise.findMany({
      where: { name: { in: t.exercises.map((e) => e.name) }, createdById: null },
      select: { id: true, name: true },
    });
    const byName = new Map(matched.map((e) => [e.name, e.id]));

    const items = t.exercises
      .map((e, index) => {
        const exerciseId = byName.get(e.name);
        return exerciseId
          ? { exerciseId, order: index, sets: e.sets, reps: e.reps, restSeconds: e.restSeconds }
          : null;
      })
      .filter((x): x is NonNullable<typeof x> => x !== null);

    await prisma.workoutPlan.create({
      data: {
        userId: null,
        name: t.name,
        description: t.description,
        workoutType: t.workoutType,
        daysPerWeek: t.daysPerWeek,
        estimatedMinutes: t.estimatedMinutes,
        isActive: false,
        exercises: { create: items },
      },
    });
    createdPlans++;
  }

  console.log(
    `Seed done. Added ${created} exercises, updated ${updated} exercises, and added ${createdPlans} templates.`
  );
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());