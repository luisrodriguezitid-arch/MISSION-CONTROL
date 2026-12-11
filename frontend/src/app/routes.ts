import { Routes } from '@angular/router';
import { HomeComponent } from './pages/home.component';
import { MissionsComponent } from './pages/missions.component';
import { PartsComponent } from './pages/parts.component';
import { RankingComponent } from './pages/ranking.component';

export const routes: Routes = [
  { path: '', component: HomeComponent },
  { path: 'misiones', component: MissionsComponent },
  { path: 'piezas', component: PartsComponent },
  { path: 'ranking', component: RankingComponent },
  { path: '**', redirectTo: '' },
];
