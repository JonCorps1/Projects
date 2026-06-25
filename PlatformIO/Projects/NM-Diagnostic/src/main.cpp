/*
#include <Arduino.h>
#include <Wire.h>
#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>
#include <Adafruit_MLX90614.h>
// Create an object to represent our sensor
Adafruit_MPU6050 mpu;
Adafruit_MLX90614 mlx = Adafruit_MLX90614();
void setup() {
  // Start the serial monitor at high speed so Python can read it quickly
  Serial.begin(115200);
  
  // Wait for the serial monitor to open
  while (!Serial)
    delay(10);

  Serial.println("Starting MEADMAT ESP32 Sensor Node...");

  // Initialize the I2C communication. 
  // For ESP32 WROOM-32, the default pins are SDA = 21, SCL = 22.
  Wire.begin(21, 22);

  // Try to find the MPU6050 sensor
  if (!mpu.begin()) {
    Serial.println("Failed to find MPU6050 chip. Check your wiring!");
    while (1) {
      delay(10); // Halt the program if no sensor is found
    }
  }
  Serial.println("MPU6050 Found!");

  // Set sensor ranges for machinery vibration (High G-force)
  mpu.setAccelerometerRange(MPU6050_RANGE_8_G);
  mpu.setGyroRange(MPU6050_RANGE_500_DEG);
  mpu.setFilterBandwidth(MPU6050_BAND_21_HZ);
  
  Serial.println("Setup Complete. Ready to read data.");
  if (!mlx.begin()) {
    Serial.println("Error: MLX90614 not found! Check SDA/SCL wiring.");
  } else {
      Serial.println("MLX90614 Thermal Sensor Online!");
  }
}

void loop() {
  // Create variables to hold the raw sensor data
  sensors_event_t a, g, temp;
  mpu.getEvent(&a, &g, &temp);


  // Print the Acceleration data (m/s^2) for the X, Y, and Z axis
  // This format (X,Y,Z) makes it very easy for Python to read later
  Serial.print("Vib_X:");
  Serial.print(a.acceleration.x);
  Serial.print(", Vib_Y:");
  Serial.print(a.acceleration.y);
  Serial.print(", Vib_Z:");
  Serial.println(a.acceleration.z);
  // Read and print temperature data
Serial.print("Temp_Ambient:"); 
Serial.print(mlx.readAmbientTempC()); 
Serial.print(" C, Temp_Object:");
Serial.print(mlx.readObjectTempC());
Serial.println(" C");

delay(100); // Small delay to keep the Serial Monitor readable
}
*/

#include <Arduino.h>
#include <Wire.h>

void setup() {
  Serial.begin(115200);
  while (!Serial); 
  Wire.begin(21, 22); // SDA = 21, SCL = 22
  Serial.println("\n--- I2C Scanner Ready ---");
}

void loop() {
  byte error, address;
  int nDevices = 0;

  Serial.println("Scanning...");

  for(address = 1; address < 127; address++ ) {
    Wire.beginTransmission(address);
    error = Wire.endTransmission();

    if (error == 0) {
      Serial.print("Device found at address 0x");
      if (address < 16) Serial.print("0");
      Serial.println(address, HEX);
      nDevices++;
    }
  }
  
  if (nDevices == 0) Serial.println("No I2C devices found. Check Power/GND/SDA/SCL.");
  else Serial.println("Scan complete.");

  delay(2000); 
}