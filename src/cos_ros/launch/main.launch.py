import os
from ament_index_python.packages import get_package_prefix
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, Shutdown
from launch.conditions import IfCondition
from launch.substitutions import LaunchConfiguration, PythonExpression
from launch_ros.actions import Node


def default_compute():
    node_dir = os.path.join(get_package_prefix("cos_blur"), "lib", "cos_blur")
    if os.path.exists(os.path.join(node_dir, "gpuIntra")):
        return "gpuIntra"
    return "cpuCompute"


def generate_launch_description():
    compute = LaunchConfiguration("compute")
    camera_params = [{
        "path": LaunchConfiguration("path"),
        "period_ms": LaunchConfiguration("period_ms"),
    }]
    intra_params = {
        "use_camera": LaunchConfiguration("use_camera"),
        "width": LaunchConfiguration("width"),
        "height": LaunchConfiguration("height"),
    }
    cpu_size = {"width": 1920, "height": 1080}
    run_camera = PythonExpression([
        "'", compute, "' == 'cpuCompute' and '",
        LaunchConfiguration("use_camera"), "' == 'true'"])
    remap = [("image_raw", LaunchConfiguration("image_topic"))]

    return LaunchDescription([
        DeclareLaunchArgument(
            "compute",
            default_value=default_compute(),
            choices=["cpuCompute", "gpuIntra"]),
        DeclareLaunchArgument(
            "path", default_value=os.path.expanduser("~/input.rgb")),
        DeclareLaunchArgument("period_ms", default_value="33"),
        DeclareLaunchArgument("width", default_value="0"),
        DeclareLaunchArgument("height", default_value="0"),
        DeclareLaunchArgument(
            "use_camera", default_value="true", choices=["true", "false"]),
        DeclareLaunchArgument("image_topic", default_value="image_raw"),
        Node(package="cos_blur", executable="camera", output="screen",
             parameters=camera_params + [cpu_size],
             condition=IfCondition(run_camera),
             remappings=remap, on_exit=Shutdown()),
        Node(package="cos_blur", executable=compute, output="screen",
             parameters=camera_params + [intra_params],
             remappings=remap, on_exit=Shutdown()),
        Node(package="cos_blur", executable="measure", output="screen"),
    ])