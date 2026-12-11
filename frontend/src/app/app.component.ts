import { Component } from '@angular/core';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';

@Component({
  selector: 'app-root', standalone: true, imports: [RouterOutlet, RouterLink, RouterLinkActive],
  template: `
    <header class="nav">
      <a routerLink="/" class="brand"><img src="assets/ship.png" alt="" /> MISSION CONTROL</a>
      <nav>
        <a routerLink="/" routerLinkActive="on" [routerLinkActiveOptions]="{ exact: true }">Inicio</a>
        <a routerLink="/misiones" routerLinkActive="on">Misiones</a>
        <a routerLink="/piezas" routerLinkActive="on">Piezas</a>
        <a routerLink="/ranking" routerLinkActive="on">Ranking</a>
      </nav>
    </header>
    <main><router-outlet /></main>
    <footer>Hecho en 48 horas con Godot 4, Node.js, MySQL y Angular.</footer>`,
})
export class AppComponent {}
