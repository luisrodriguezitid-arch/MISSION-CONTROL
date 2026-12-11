import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';

export interface Planet { id: string; name: string; unlockMissionId: string | null; missionCount: number; }
export interface Part { id: number; code: string; name: string; type: string; description: string; mass: number; cost: number;
  energyUse: number; fuelCapacity: number; cargoCapacity: number; hullStrength: number; thrust: number; energyOutput: number; }
export interface Mission { id: string; planetId: string; title: string; description: string; timeLimit: number; rewardCredits: number;
  rewardParts: string[]; objectives: { code: string; text: string }[]; failConditions: string[];
  shipRequirements: { minFuel: number; minCargo: number; minHull: number; requiredParts: string[] };
  events: { id: string; text: string; chance: number; counterPart: string | null }[]; }
export interface Stats { players: number; flights: number; completed: number; topScore: number; }
export interface Entry { player: string; missionId: string; score: number; bestTime: number; }

@Injectable({ providedIn: 'root' })
export class ApiService {
  private http = inject(HttpClient);
  planets = () => this.http.get<Planet[]>('/api/planets');
  parts = () => this.http.get<Part[]>('/api/components');
  missionList = () => this.http.get<{ id: string }[]>('/api/missions');
  mission = (id: string) => this.http.get<Mission>('/api/missions/' + id);
  stats = () => this.http.get<Stats>('/api/stats');
  leaderboard = (missionId = '') => this.http.get<Entry[]>('/api/leaderboard', { params: missionId ? { missionId } : {} });
}
