#include <Wire.h> 
#include <LiquidCrystal_I2C.h>

// Try 0x27, if no luck, change to 0x3F
LiquidCrystal_I2C lcd(0x27, 16, 2); 

void setup() {
  Wire.begin();
  lcd.init();
  lcd.backlight(); // This is the command!
  lcd.setCursor(0,0);
  lcd.print("Backlight ON!");
}

void loop() {}
