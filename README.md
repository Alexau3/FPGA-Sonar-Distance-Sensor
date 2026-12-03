# FPGA-Sonar-Distance-Sensor
This repo contains our CSE371 Final project. 

Project Description
We will build a sonar radar on the DE1-SoC board. There will be an ultrasonic sensor attached to a servo that sweeps the sensor across an area up to 180 degrees, the FPGA draws the detected objects on a VGA monitor.

At each angle step the system will move the servo, ping the sensor, and times the echo and store the distance calculated.

Some features of the radar are a fading trails feature, the user will be able to see the last 4 readings at each angle with older readings being drawn dimmer to differ from the new readings. There will also be an intruder mode, this mode essentially saves a baseline of the area with one sweep, readings after the baseline that differ will be highlighted in red on the monitor. Lastly, there will be an adjustable sector. The user will be able to input left and right limits of the servo so that the sweep will stay within the bounds given. 

If we have enough time after these initial implementations, we plan on having an audio cue whenever the sweep captures an object.
