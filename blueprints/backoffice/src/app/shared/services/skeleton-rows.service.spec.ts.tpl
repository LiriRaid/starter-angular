import { TestBed } from '@angular/core/testing';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SkeletonRowsService } from './skeleton-rows.service';

describe('SkeletonRowsService', () => {
  it('las pistas que vuelven a llegar ponen las cifras sin pisar la forma de lo ya visto', () => {
    const service = TestBed.inject(SkeletonRowsService);
    const store = TestBed.inject(SkeletonHintsStore);
    service.learn('roles', { rows: [{ name: 'Ventas' }] });
    store.set({ roles: { rows: 3, 'rows:0:name': 400 } });
    expect(store.hints()['roles']!['rows']).toBe(3);
    expect(typeof store.hints()['roles']!['rows:0:name']).toBe('string');
  });

  it('lee las pistas de una región, las guarda en memoria y las descarta a petición', () => {
    const service = TestBed.inject(SkeletonRowsService);
    const store = TestBed.inject(SkeletonHintsStore);
    expect(store.known()).toBe(false);
    store.set({ users: { rows: 1, 'rows:0:name': 300 }, other: { rows: 7 } });
    expect(store.known()).toBe(true);
    expect(service.pending('users', 'rows', { name: 'Ana' }, 5)).toHaveLength(1);
    service.learn('users', { rows: [{ name: 'Ana' }, { name: 'Bea' }] });
    expect(service.pending('users', 'rows', { name: 'Ana' }, 5)).toHaveLength(2);
    expect(service.pending('other', 'rows', { name: 'x' }, 5)).toHaveLength(7);
    store.clear();
    expect(store.known()).toBe(false);
    expect(service.pending('users', 'rows', { name: 'Ana' }, 3)).toHaveLength(3);
  });

  it('conserva lo que sabía de una lista que la siguiente respuesta no contó a tiempo', () => {
    const service = TestBed.inject(SkeletonRowsService);
    const store = TestBed.inject(SkeletonHintsStore);
    store.set({ products: { rows: 143 }, orders: { rows: 4 } });
    store.set({ orders: { rows: 5 } });
    expect(service.count('products', 'rows')).toBe(143);
    expect(service.count('orders', 'rows')).toBe(5);
  });

  it('ignora lo que no sea un número', () => {
    const service = TestBed.inject(SkeletonRowsService);
    const store = TestBed.inject(SkeletonHintsStore);
    store.set({ users: { rows: 'muchas', 'rows:0:name': 300 } });
    expect(service.pending('users', 'rows', { name: 'Ana' }, 4)).toHaveLength(4);
    store.set('nada');
    expect(store.known()).toBe(false);
  });
});
