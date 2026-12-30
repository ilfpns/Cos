import os
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node


def generate_launch_description():
    compute = LaunchConfiguration('compute')
    path = LaunchConfiguration('path')
    period_ms = LaunchConfiguration('period_ms')

    return LaunchDescription([
        DeclareLaunchArgument(
            'compute',
            default_value='cpuCompute',
            choices=['cpuCompute', 'gpuCompute', 'gpuWorker']),
        DeclareLaunchArgument(
            'path', default_value=os.path.expanduser('~/input.rgb')),
        DeclareLaunchArgument('period_ms', default_value='33'),
        Node(
            package='cos_blur',
            executable='camera',
            name='CameraNode',
            output='screen',
            parameters=[{'path': path, 'period_ms': period_ms}],
        ),
        Node(
            package='cos_blur',
            executable=compute,
            name=compute,
            output='screen',
        ),
        Node(
            package='cos_blur',
            executable='measure',
            name='measureNode',
            output='screen',
        ),
    ])
