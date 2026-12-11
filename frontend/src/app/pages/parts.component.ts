import { Component, OnInit, inject, signal } from '@angular/core';
import { ApiService, Part } from '../api.service';

@Component({
  standalone: true,
  template: `
    <h2>Catálogo de piezas</h2>
    <div class="tabs">
      @for (t of types(); track t) { <button class="tab" [class.on]="t === sel()" (click)="sel.set(t)">{{ t }}</button> }
    </div>
    <div class="grid">
      @for (p of shown(); track p.id) {
        <article class="card part">
          <h3>{{ p.name }}</h3><p class="dim">{{ p.description }}</p>
          <div class="bar"><label>Masa</label><i [style.width.%]="p.mass / 1.4"></i><span>{{ p.mass }}</span></div>
          <div class="bar"><label>Costo</label><i class="warn" [style.width.%]="p.cost / 3"></i><span>{{ p.cost }}</span></div>
          @if (p.thrust) { <div class="bar"><label>Empuje</label><i class="good" [style.width.%]="p.thrust"></i><span>{{ p.thrust }}</span></div> }
          @if (p.fuelCapacity) { <div class="bar"><label>Combustible</label><i class="good" [style.width.%]="p.fuelCapacity"></i><span>{{ p.fuelCapacity }}</span></div> }
          @if (p.hullStrength) { <div class="bar"><label>Casco</label><i class="good" [style.width.%]="p.hullStrength * 3"></i><span>+{{ p.hullStrength }}</span></div> }
        </article>
      }
    </div>`,
})
export class PartsComponent implements OnInit {
  private api = inject(ApiService);
  parts = signal<Part[]>([]); sel = signal('todas');
  types = () => ['todas', ...new Set(this.parts().map(p => p.type))];
  shown = () => this.parts().filter(p => this.sel() === 'todas' || p.type === this.sel());
  ngOnInit() { this.api.parts().subscribe(p => this.parts.set(p)); }
}
