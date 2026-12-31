import os
from ament_index_python.packages import get_package_prefix
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, Shutdown
from launch.conditions import UnlessCondition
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
    is_intra = PythonExpression(["'", compute, "' == 'gpuIntra'"])

    return LaunchDescription([
        DeclareLaunchArgument(
            "compute",
            default_value=default_compute(),
            choices=["cpuCompute", "gpuIntra"]),
        DeclareLaunchArgument(
            "path", default_value=os.path.expanduser("~/input.rgb")),
        DeclareLaunchArgument("period_ms", default_value="33"),
        Node(package="cos_blur", executable="camera", output="screen",
             parameters=camera_params, condition=UnlessCondition(is_intra),
             on_exit=Shutdown()),
        Node(package="cos_blur", executable=compute, output="screen",
             parameters=camera_params, on_exit=Shutdown()),
        Node(package="cos_blur", executable="measure", output="screen"),
    ])