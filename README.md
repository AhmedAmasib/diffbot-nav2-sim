# diffbot_sim — ROS 2 + Gazebo diff-drive robot with Nav2 (pure simulation)

Target: Ubuntu 24.04 (native or WSL2), ROS 2 Jazzy, Gazebo Harmonic.

## Install
    sudo apt install ros-jazzy-ros-gz ros-jazzy-nav2-bringup ros-jazzy-slam-toolbox \
      ros-jazzy-teleop-twist-keyboard ros-jazzy-xacro ros-jazzy-rviz2 ros-jazzy-nav2-map-server

## Build
    mkdir -p ~/ros2_ws/src && cp -r diffbot_sim ~/ros2_ws/src/
    cd ~/ros2_ws && source /opt/ros/jazzy/setup.bash
    colcon build --symlink-install && source install/setup.bash

## Stage 1 — robot drives in Gazebo
    ros2 launch diffbot_sim sim.launch.py
    # new terminal
    ros2 run teleop_twist_keyboard teleop_twist_keyboard
    # check:  ros2 topic list | grep -E "scan|odom|cmd_vel|tf"
    #         rviz2  (Fixed Frame: odom; add RobotModel, LaserScan /scan, TF)

## Stage 2 — build a map with slam_toolbox
    ros2 launch diffbot_sim slam.launch.py
    ros2 run teleop_twist_keyboard teleop_twist_keyboard   # drive around the whole room slowly
    rviz2   # Fixed Frame: map, add Map /map
    # when the map looks good:
    ros2 run nav2_map_server map_saver_cli -f ~/ros2_ws/src/diffbot_sim/maps/room

## Stage 3 — autonomous navigation with Nav2
    ./src/diffbot_sim/scripts/setup_nav2_params.sh   # once: copies + patches stock Nav2 params
    colcon build --symlink-install && source install/setup.bash
    ros2 launch diffbot_sim nav.launch.py
    # RViz: "2D Pose Estimate" at the spawn point (map origin), then "Nav2 Goal"

The map origin is where the robot started during mapping (-3.5, -3.5 in the world),
so always spawn at the default pose when using the saved map.

## Troubleshooting
- No /scan data (WSL2/GPU): in worlds/room.sdf change ogre2 -> ogre, or launch with software rendering:
  `LIBGL_ALWAYS_SOFTWARE=1`.
- Robot spins/doesn't move: check `ros2 topic echo /cmd_vel` and `gz topic -l`.
- Ubuntu 22.04 / Humble: use `ros-humble-ros-gzharmonic` and Gazebo Harmonic packages; the files are the same.
