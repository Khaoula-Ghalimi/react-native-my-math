import type { HybridObject } from 'react-native-nitro-modules'
import type { Frame } from "react-native-vision-camera";

export interface Detection {
  classId: number
  confidence: number
  x1: number
  y1: number
  x2: number
  y2: number
}

export interface MyMath extends HybridObject<{ ios: 'swift', android: 'kotlin' }> {
  sum(num1: number, num2: number): number
  sub(num1: number, num2: number): number
  processFrame(width: number, height: number): string
  loadYolo(): string
  detect(frame: Frame): Detection[]
  detectImage(path: string): Detection[]
}