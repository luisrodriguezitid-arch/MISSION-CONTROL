import { Component, OnInit, inject, signal } from '@angular/core';
import { ApiService, Entry } from '../api.service';

@Component({
  standalone: true,
  template: `
    <h2>Ranking de pilotos</h2>
    <div class="tabs">
      @for (m of ['', 'moon_1', 'moon_2', 'moon_3']; track m) { <button class="tab" [class.on]="m === sel()" (click)="load(m)">{{ m || 'Todas' }}</button> }
    </div>
    <table class="card">
      <thead><tr><th>#</th><th>Piloto</th><th>Misión</th><th>Puntos</th><th>Mejor tiempo</th></tr></thead>
      <tbody>
        @for (e of rows(); track $index) {
          <tr [class.top]="$index < 3"><td>{{ $index === 0 ? '🥇' : $index === 1 ? '🥈' : $index === 2 ? '🥉' : $index + 1 }}</td>
            <td>{{ e.player }}</td><td>{{ e.missionId }}</td><td>{{ e.score }}</td><td>{{ e.bestTime }} s</td></tr>
        } @empty { <tr><td colspan="5" class="dim">Aún no hay vuelos completados.</td></tr> }
      </tbody>
    </table>`,
})
export class RankingComponent implements OnInit {
  private api = inject(ApiService);
  rows = signal<Entry[]>([]); sel = signal('');
  ngOnInit() { this.load(''); }
  load(m: string) { this.sel.set(m); this.api.leaderboard(m).subscribe(r => this.rows.set(r)); }
}
