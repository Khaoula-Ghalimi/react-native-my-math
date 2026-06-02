import { NitroModules } from 'react-native-nitro-modules'
import type { MyMath as MyMathSpec } from './specs/my-math.nitro'

export const MyMath =
  NitroModules.createHybridObject<MyMathSpec>('MyMath')