cmake_minimum_required(VERSION 3.8)
project(diffbot_sim)

find_package(ament_cmake REQUIRED)

install(DIRECTORY urdf worlds config launch maps scripts
  DESTINATION share/${PROJECT_NAME})

ament_package()
