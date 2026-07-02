"use client";

import { useRef, useMemo } from "react";
import { Canvas, useFrame } from "@react-three/fiber";
import { Float, MeshTransmissionMaterial } from "@react-three/drei";
import type * as THREE from "three";

function Coin({ position, color, scale = 1 }: { position: [number, number, number]; color: string; scale?: number }) {
  const meshRef = useRef<THREE.Mesh>(null);

  useFrame((_state, delta) => {
    if (meshRef.current) {
      meshRef.current.rotation.x += delta * 0.3;
      meshRef.current.rotation.y += delta * 0.5;
    }
  });

  return (
    <Float speed={1.5} rotationIntensity={0.2} floatIntensity={0.5}>
      <mesh ref={meshRef} position={position} scale={scale}>
        <cylinderGeometry args={[0.5, 0.5, 0.08, 32]} />
        <meshStandardMaterial
          color={color}
          metalness={0.8}
          roughness={0.2}
        />
      </mesh>
    </Float>
  );
}

function RupeeSymbol({ position }: { position: [number, number, number] }) {
  const groupRef = useRef<THREE.Group>(null);

  useFrame((state) => {
    if (groupRef.current) {
      groupRef.current.position.y += Math.sin(state.clock.elapsedTime * 0.5) * 0.001;
    }
  });

  return (
    <group ref={groupRef} position={position}>
      <Float speed={2} rotationIntensity={0.5} floatIntensity={0.3}>
        <mesh>
          <torusKnotGeometry args={[0.3, 0.1, 64, 8]} />
          <meshStandardMaterial
            color="#34D399"
            metalness={0.9}
            roughness={0.1}
            emissive="#34D399"
            emissiveIntensity={0.1}
          />
        </mesh>
      </Float>
    </group>
  );
}

function Scene() {
  const coins = useMemo(() => {
    const positions: Array<{ pos: [number, number, number]; color: string; scale: number }> = [];
    const colors = ["#4A90D9", "#34D399", "#8B5CF6", "#F59E0B", "#EF4444"];
    for (let i = 0; i < 12; i++) {
      positions.push({
        pos: [
          (Math.random() - 0.5) * 12,
          (Math.random() - 0.5) * 8,
          (Math.random() - 0.5) * 6 - 2,
        ],
        color: colors[i % colors.length],
        scale: Math.random() * 0.6 + 0.4,
      });
    }
    return positions;
  }, []);

  return (
    <>
      <ambientLight intensity={0.4} />
      <pointLight position={[10, 10, 10]} intensity={0.8} />
      <pointLight position={[-10, -5, -10]} intensity={0.4} color="#4A90D9" />
      <directionalLight position={[0, 5, 5]} intensity={0.3} />

      {coins.map((coin, i) => (
        <Coin key={i} position={coin.pos} color={coin.color} scale={coin.scale} />
      ))}

      <RupeeSymbol position={[-3, 1.5, -3]} />
      <RupeeSymbol position={[3, -1, -4]} />
      <RupeeSymbol position={[0, -2.5, -5]} />
    </>
  );
}

export function ThreeScene() {
  return (
    <div className="absolute inset-0 pointer-events-none">
      <Canvas
        camera={{ position: [0, 0, 6], fov: 50 }}
        dpr={[1, 1.5]}
        gl={{ antialias: true, alpha: true }}
        style={{ background: "transparent" }}
      >
        <Scene />
      </Canvas>
    </div>
  );
}
