import os
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node
from ament_index_python.packages import get_package_share_directory

def generate_launch_description():
    path = LaunchConfiguration('path')
    period_ms = LaunchConfiguration('period_ms')

    return LaunchDescription([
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
            executable='cpuCompute',
            name='cpuCompute',
            output='screen',
        ),
        Node(
            package='cos_blur',
            executable='measure',
            name='measureNode',
            output='screen',
        ),
    ])



if __name__ == '__main__':
    generate_launch_description()
