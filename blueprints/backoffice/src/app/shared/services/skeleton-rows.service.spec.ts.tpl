import { TestBed } from '@angular/core/testing';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { SkeletonRowsService } from './skeleton-rows.service';

describe('SkeletonRowsService', () => {
  it('reads the hints of a region, keeps them in memory and drops them on request', () => {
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

  it('keeps what it knew of a list the next answer did not count in time', () => {
    const service = TestBed.inject(SkeletonRowsService);
    const store = TestBed.inject(SkeletonHintsStore);
    store.set({ products: { rows: 143 }, orders: { rows: 4 } });
    store.set({ orders: { rows: 5 } });
    expect(service.count('products', 'rows')).toBe(143);
    expect(service.count('orders', 'rows')).toBe(5);
  });

  it('ignores anything that is not a number', () => {
    const service = TestBed.inject(SkeletonRowsService);
    const store = TestBed.inject(SkeletonHintsStore);
    store.set({ users: { rows: 'muchas', 'rows:0:name': 300 } });
    expect(service.pending('users', 'rows', { name: 'Ana' }, 4)).toHaveLength(4);
    store.set('nada');
    expect(store.known()).toBe(false);
  });
});
