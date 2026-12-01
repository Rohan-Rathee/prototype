# Prototype The Game

a game where you build your vehicle as you drive, as survive the terrain and the obstacles. Inspired by the bait and switch mobile games about drawing tyres, and polybridge
basically polybridge but you are the car

<img width="1197" height="623" alt="Screenshot 2026-11-27 164500" src="https://github.com/user-attachments/assets/45f15f10-cb88-44cc-a81d-5496954b6aa9" />
<img width="569" height="358" alt="Screenshot 2026-11-27 201146" src="https://github.com/user-attachments/assets/6b4ab2a5-eb48-4822-b6f3-71298ed08054" />
<img width="747" height="674" alt="Screenshot 2026-11-29 220112" src="https://github.com/user-attachments/assets/2ea97741-2dbf-4774-9ac7-9bd1d2743fa6" />
<img width="717" height="533" alt="image" src="https://github.com/user-attachments/assets/75b4772c-58b8-4cc9-a369-58cb73689b33" />


## Current Features

1. Procedurally generated 3D terrain using FastNoiseLite.
2. jolt based 3d beam chassis.
3. Independent rigid bodies for structural components.
4. Joints with unique properties.
5. Spring stiffness and damping.
6. Beams break if you crash,(or even drive fast for ease of feature showcase).
7. Stress-based beam colouring, transitioning from green to red.
8. Vehicle reset functionality.

## How to run
download and run the exe and it should do the rest in windows

## Controls

W / S to accelerate and reverse.

A / D to steer.(disabled for now)

Space to brake the vehicle.

---

## Architecture Overview

The current architecture is split into several conceptual layers with the following folder struct
<img width="403" height="325" alt="image" src="https://github.com/user-attachments/assets/a88d8026-779d-4068-93be-258e323b62d4" />


what it basically does is it creates boxes(currently useless), beams, joints as jolt physics objects of rigidbodies and hinge, pin type joints. jolt then calculates forces, collisions, movement, and joint constraints multiple times per physics tick, depending on the solver settings configured in Godot.

to supplement it all this has support for Terrain Gen, Structural failure and Suspension

## The Physics

The project uses Godot's built-in physics architecture with Jolt as the physics backend.


##Future Stuff

1. Ai to race against
2. Live edit components
3. draw your own tyres
4. live edit stuff like stiffness and suspension -ness
5. big maps and racecourses
