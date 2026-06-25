#include <Wire.h>
#include "LiquidCrystal_I2C.h"
#include <DHT.h>

#define Type DHT11
int sensePin = 8;
DHT HT(sensePin, Type);

int echoPin = 3;
int trigPin = 2;
int buttonPin = 13;
int redPin = 12;
int bluePin = 11;
int greenPin = 10;

// Variables
float humidity, tempC, duration, distance;
bool isRunning = false;      // Toggle state
bool lastButtonState = HIGH; // For debouncing

LiquidCrystal_I2C lcd(0x27, 16, 2);

void setup() {
  Serial.begin(9600);
  HT.begin();
  pinMode(trigPin, OUTPUT);
  pinMode(echoPin, INPUT);
  pinMode(buttonPin, INPUT_PULLUP);
  pinMode(redPin, OUTPUT);
  pinMode(bluePin, OUTPUT);
  pinMode(greenPin, OUTPUT);

  lcd.init();
  lcd.backlight();

  // CSV Header for MLR Model
  Serial.println("Temp_C,Humidity_%,Distance_CM,Impulse_uS");
}

void loop() {
  bool currentButtonState = digitalRead(buttonPin);

  // Toggle Logic: Check if button is pressed (LOW) and was previously NOT pressed
  if (currentButtonState == LOW && lastButtonState == HIGH) {
    delay(200); // Simple debounce
    isRunning = !isRunning; 
    lcd.clear();
  }
  lastButtonState = currentButtonState;

  if (isRunning) {
    // --- RUNNING STATE ---
    digitalWrite(greenPin, LOW);
    digitalWrite(redPin, HIGH); // Red means "Recording"

    // 1. Measure Temp and Humidity
    humidity = HT.readHumidity();
    tempC = HT.readTemperature();

    // 2. Measure Impulse (Pulse Duration) - Average of 5 for stability
    float timeAve = 0;
    for (int j = 0; j < 5; j++) {
      digitalWrite(trigPin, LOW);
      delayMicroseconds(2);
      digitalWrite(trigPin, HIGH);
      delayMicroseconds(10);
      digitalWrite(trigPin, LOW);
      timeAve += pulseIn(echoPin, HIGH);
      delay(10);
    }
    timeAve = timeAve / 5.0;

    // 3. Calculate Distance based on current Temp
    // Speed of sound in cm/uS = (331.3 + 0.606 * tempC) / 10000
    float speedOfSound = (331.3 + (0.606 * tempC)) / 10000.0;
    distance = (timeAve * speedOfSound) / 2.0;

    // 4. Output to Serial (CSV Format)
    Serial.print(tempC);    Serial.print(",");
    Serial.print(humidity); Serial.print(",");
    Serial.print(distance); Serial.print(",");
    Serial.println(timeAve);

    // 5. Update LCD
    lcd.setCursor(0, 0);
    lcd.print("T:"); lcd.print(tempC,1); 
    lcd.print(" H:"); lcd.print(humidity,0);
    lcd.setCursor(0, 1);
    lcd.print("D:"); lcd.print(distance,1);
    lcd.print("cm P:"); lcd.print((int)timeAve);

    // 6. 5-Second Interval (Checks button during wait)
    for (int i = 0; i < 50; i++) {
      if (digitalRead(buttonPin) == LOW) { 
        isRunning = false; 
        break; 
      }
      delay(100); 
    }
    
  } else {
    // --- IDLE STATE ---
    digitalWrite(redPin, LOW);
    digitalWrite(greenPin, HIGH); // Green means "Ready"
    lcd.setCursor(0, 0);
    lcd.print("SYSTEM READY");
    lcd.setCursor(0, 1);
    lcd.print("Press to Start  ");
  }
}




