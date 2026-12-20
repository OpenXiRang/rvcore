name := "rvcore-superset"
version := "0.2.0"
scalaVersion := "2.13.16"

val spinalVersion = "1.15.1"

libraryDependencies ++= Seq(
  "com.github.spinalhdl" %% "spinalhdl-core" % spinalVersion,
  "com.github.spinalhdl" %% "spinalhdl-lib"  % spinalVersion,
  compilerPlugin("com.github.spinalhdl" %% "spinalhdl-idsl-plugin" % spinalVersion),
  "org.scalatest" %% "scalatest" % "3.2.19" % Test
)

fork := true
