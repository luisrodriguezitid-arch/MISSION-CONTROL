import { DecimalPipe } from '@angular/common';
import { Component, OnInit, inject, signal } from '@angular/core';
import { ApiService, Mission, Planet } from '../api.service';

@Component({
  standalone: true,
  template: `
    <h2>Misiones</h2>
    <div class="tabs">
      @for (p of planets(); track p.id) {
        <button class="tab" [class.on]="p.id === sel()" (click)="sel.set(p.id)">
          <img [src]="'assets/planet_' + p.id + '.png'" alt="" />{{ p.name }}
          @if (p.unlockMissionId) { <small>🔒 tras {{ p.unlockMissionId }}</small> }
        </button>
      }
    </div>
    <div class="grid">
      @for (m of current(); track m.id) {
        <article class="card mission">
          <h3>{{ m.title }}</h3><p class="dim">{{ m.description }}</p>
          <p class="chips"><span>⏱ {{ m.timeLimit }} s</span><span>💰 {{ m.rewardCredits }}</span>
            @for (r of m.rewardParts; track r) { <span>🎁 {{ r }}</span> }</p>
          <h4>Objetivos</h4><ul>@for (o of m.objectives; track o.code) { <li>{{ o.text }}</li> }</ul>
          <h4>Requisitos de la nave</h4>
          <p class="dim">Combustible ≥ {{ m.shipRequirements.minFuel }} · Carga ≥ {{ m.shipRequirements.minCargo }} · Casco ≥ {{ m.shipRequirements.minHull }}</p>
          <h4>Eventos</h4><ul class="bad">@for (e of m.events; track e.id) { <li>{{ e.text }} ({{ e.chance * 100 | number: '1.0-0' }}%)</li> }</ul>
        </article>
      } @empty { <p class="dim">Próximamente: las misiones de este destino están en diseño.</p> }
    </div>`,
  imports: [DecimalPipe],
})
export class MissionsComponent implements OnInit {
  private api = inject(ApiService);
  planets = signal<Planet[]>([]); missions = signal<Mission[]>([]); sel = signal('moon');
  current = () => this.missions().filter(m => m.planetId === this.sel());
  ngOnInit() {
    this.api.planets().subscribe(p => this.planets.set(p));
    this.api.missionList().subscribe(list => list.forEach(x => this.api.mission(x.id).subscribe(m => this.missions.update(a => [...a, m].sort((p, q) => p.id.localeCompare(q.id))))));
  }
}
