import { Injector } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { SKELETON_SHAPE } from '@shared/utils/skeleton-rows';
import { provideSampleData } from './data.providers';
import { sampleSkeletonHints } from './sample-skeleton-hints';

describe('pistas del skeleton de ejemplo', () => {
  it('anuncian las filas y las formas de cada pantalla, sin ningún dato', async () => {
    TestBed.configureTestingModule({ providers: [provideSampleData()] });
    const hints = await sampleSkeletonHints(TestBed.inject(Injector));
    for (const region of ['orders', 'products', 'customers', 'users', 'roles', 'permissions', 'conversations', 'mail', 'metrics', 'notifications']) {
      expect(Object.keys(hints[region] ?? {}).length, region).toBeGreaterThan(0);
      expect(Object.values(hints[region]!).every((value) => typeof value === 'number' || SKELETON_SHAPE.test(value)), region).toBe(true);
    }
    expect(hints['orders']!['rows']).toBeGreaterThan(0);
    expect(hints['orders']!['rows:0:name']).toMatch(SKELETON_SHAPE);
  });
});
