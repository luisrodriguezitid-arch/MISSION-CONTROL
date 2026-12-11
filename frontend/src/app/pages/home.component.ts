import { Component, OnInit, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { ApiService, Stats } from '../api.service';

@Component({
  standalone: true, imports: [RouterLink],
  template: `
    <section class="hero">
      <div>
        <p class="kicker">S P A C E &nbsp; S I M U L A T O R</p>
        <h1>MISSION<br>CONTROL</h1>
        <p class="lead">Elige una misión, construye tu nave y aterriza en la Luna, Marte y los asteroides. Tu progreso vive en la base de datos.</p>
        <a class="btn" routerLink="/misiones">Ver misiones</a>
        <a class="btn ghost" routerLink="/ranking">Ranking de pilotos</a>
      </div>
      <div class="hero-art"><img class="planet" src="assets/planet_moon.png" alt="Luna" /><img class="rocket" src="assets/ship.png" alt="Nave" /></div>
    </section>
    <section class="grid stats">
      @if (stats(); as s) {
        <div class="card"><b>{{ s.players }}</b><span>Pilotos</span></div>
        <div class="card"><b>{{ s.flights }}</b><span>Vuelos</span></div>
        <div class="card"><b>{{ s.completed }}</b><span>Misiones completadas</span></div>
        <div class="card"><b>{{ s.topScore }}</b><span>Mejor puntuación</span></div>
      } @else { <p class="dim">{{ error() ? 'No se pudo conectar con el servidor (npm run dev en /backend).' : 'Cargando…' }}</p> }
    </section>`,
})
export class HomeComponent implements OnInit {
  private api = inject(ApiService);
  stats = signal<Stats | null>(null); error = signal(false);
  ngOnInit() { this.api.stats().subscribe({ next: s => this.stats.set(s), error: () => this.error.set(true) }); }
}
