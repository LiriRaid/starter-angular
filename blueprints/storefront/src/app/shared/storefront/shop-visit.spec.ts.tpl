import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';

import { StoreShopMemory } from '@shared/store-sections/store-shop-memory';
import { NO_FILTERS } from '@shared/store-sections/store-products';
import { forgetShopElsewhere } from './shop-visit';

@Component({ template: '' })
class Blank {}

describe('forgetShopElsewhere', () => {
  const setup = async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([{ path: '**', component: Blank }])] });
    const router = TestBed.inject(Router);
    const memory = TestBed.inject(StoreShopMemory);
    forgetShopElsewhere(router, memory);
    await router.navigateByUrl('/store');
    memory.keep('shop', { filters: NO_FILTERS, page: 3, result: null });
    const visit = async (...urls: string[]) => {
      for (const url of urls) await router.navigateByUrl(url);
      return memory.recall('shop')?.page;
    };
    return { visit };
  };

  it('remembers while the visitor goes to garments and comes back to the same page', async () => {
    const { visit } = await setup();
    expect(await visit('/product/a', '/product/b', '/store')).toBe(3);
  });

  it.each(['/home', '/new-arrivals', '/profile', '/shopping-cart/checkout', '/brand/Zara'])('forgets on going to %s', async (url) => {
    const { visit } = await setup();
    expect(await visit(url)).toBeUndefined();
  });

  it('forgets on leaving a garment for another page', async () => {
    const { visit } = await setup();
    expect(await visit('/product/a', '/about')).toBeUndefined();
  });
});
