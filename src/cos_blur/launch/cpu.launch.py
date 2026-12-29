import os

from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node


def generate_launch_description():
    return LaunchDescription([
        DeclareLaunchArgument(
            "path", default_value=os.path.expanduser("~/input.rgb")),
        Node(
            package="cos_blur",
            executable="camera",
            output="screen",
            parameters=[{"path": LaunchConfiguration("path")}]),
        Node(
            package="cos_blur",
            executable="cpuCompute",
            output="screen"),
    ])
