Blink是用了HAL_Delay的外接LED闪烁实验的代码
Blink2就是没用HAL_Delay的闪烁代码
EXTI就是按钮中断LED代码
呼吸灯的PSC=72-1,ARR=100-1
舵机的PSC=720-1,ARR=2000-1
CCR=2000*0.05+角度/180*2000（0.25-0.05）
