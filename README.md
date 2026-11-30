# diffbot-nav2-sim

A differential-drive robot that maps a room with SLAM and then navigates autonomously with Nav2. Everything runs in simulation (ROS 2 Jazzy + Gazebo Harmonic).

![Demo: the robot plans a path and drives to a goal, avoiding obstacles](docs/demo.gif)

## Features

- Robot model written in **URDF/xacro**: chassis, two driven wheels, two casters and a 360° 2D lidar
- **Gazebo Harmonic** simulation with a 10 × 10 m room and obstacles
- **ROS–Gazebo bridge** for `/scan`, `/odom`, `/tf`, `/clock` and `/cmd_vel`
- **SLAM mapping** with slam_toolbox (online async)
- **Localisation** on the saved map with AMCL
- **Autonomous navigation** with Nav2: global path planning, local control and obstacle avoidance
- Goals sent by clicking in RViz

## Tech stack

ROS 2 Jazzy · Gazebo Harmonic · ros_gz · slam_toolbox · Nav2 · AMCL · RViz2 · Python launch files · Ubuntu 24.04 (WSL2)

## Architecture

```
Gazebo (DiffDrive plugin, gpu_lidar)
        │  /scan /odom /tf /clock          ▲ /cmd_vel
        ▼                                  │
   ros_gz_bridge ──────────────────────────┘
        │
        ├──► slam_toolbox        (Stage 2: builds the map)
        └──► AMCL + map_server ──► Nav2 planner + controller ──► /cmd_vel
                                         ▲
                                   RViz (goals)
```

TF tree: `map → odom → base_link → {left_wheel, right_wheel, lidar_link, front_caster, rear_caster}`

![TF tree](docs/tf_tree.png)

## How to run

Requirements: Ubuntu 24.04, ROS 2 Jazzy.

```bash
sudo apt install ros-jazzy-ros-gz ros-jazzy-navigation2 ros-jazzy-nav2-bringup \
  ros-jazzy-slam-toolbox ros-jazzy-teleop-twist-keyboard ros-jazzy-xacro

mkdir -p ~/ros2_ws/src && cd ~/ros2_ws/src
git clone https://github.com/AhmedAmasib/diffbot-nav2-sim.git
cd ~/ros2_ws && colcon build --symlink-install && source install/setup.bash
```

**Stage 1: drive the robot**

```bash
ros2 launch diffbot_sim sim.launch.py
ros2 run teleop_twist_keyboard teleop_twist_keyboard   # second terminal
```

**Stage 2: build a map**

```bash
ros2 launch diffbot_sim slam.launch.py
ros2 run teleop_twist_keyboard teleop_twist_keyboard   # drive slowly around the room
ros2 run nav2_map_server map_saver_cli -f ~/ros2_ws/src/diffbot-nav2-sim/maps/room \
  --ros-args -p use_sim_time:=true -p save_map_timeout:=10.0
```

**Stage 3: autonomous navigation**

```bash
ros2 launch diffbot_sim nav.launch.py
```

In RViz, click **Nav2 Goal** and drag on the map. The robot's start pose is set automatically.

## Results

The SLAM map of the room:

![SLAM map](docs/map.png)

The robot reached every goal I sent, including goals behind the inner walls, and steered around boxes added to its path at runtime.

### Experiment: costmap inflation radius

I changed `inflation_radius` at runtime with `ros2 param set` and compared the costmaps.

| 0.3 m | 0.9 m |
| --- | --- |
| ![inflation 0.3](docs/inflation_0.3.png) | ![inflation 0.9](docs/inflation_0.9.png) |

At 0.3 m, paths were shorter and passed close to obstacles. At 0.9 m, the halos merged in tight areas (such as the corner between a pillar and two walls), and paths stayed in the middle of open space. Every goal still succeeded because the room's gaps are about 2 m wide, but in tighter spaces a large inflation radius would block passages. I kept the default of 0.7 m.

## What I learned

- **Nav2 stayed inactive.** The planner and BT navigator never activated, and the log repeated "waiting for transform base_link → map". The `map` frame is published by AMCL only after it receives an initial pose, so the global costmap waited forever. I fixed it by setting `set_initial_pose: true` with the spawn pose in the AMCL parameters, so the robot is localised at startup.
- **slam_toolbox published no map at first.** The node was active, but it only adds a scan after the robot moves 0.2 m or turns about 11°. Once the robot moved, `/map` appeared.
- **Fast driving degrades SLAM.** Fast turns made the scan and odometry drift apart; driving slowly and closing the loop gave a clean map.
- **RViz showed no robot.** `/robot_description` is published once, with transient-local durability, so the RobotModel display must use the same QoS.
- **Sim time matters.** Every node uses `use_sim_time: true`, because Gazebo runs slower than real time on WSL2.
- **Environment setup.** Two Ubuntu distributions were installed under WSL; ROS 2 Jazzy needs Ubuntu 24.04 specifically, so I set that one as the default.

## Next steps

- Add an IMU and fuse it with wheel odometry using `robot_localization` (EKF)
- Add a depth camera and a 3D obstacle layer
- Write a custom behaviour tree and a waypoint-patrol node in Python
- Run the same stack on a physical robot

## Project structure

```
config/   bridge.yaml, slam_toolbox.yaml, nav2_params.yaml, view.rviz
launch/   sim.launch.py, slam.launch.py, nav.launch.py
maps/     room.pgm, room.yaml
urdf/     diffbot.urdf.xacro
worlds/   room.sdf
docs/     demo GIF and screenshots
```

## License

MIT
