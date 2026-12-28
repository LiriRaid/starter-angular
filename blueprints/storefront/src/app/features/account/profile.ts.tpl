import { Location } from '@angular/common';
import { ChangeDetectionStrategy, Component, effect, inject, signal } from '@angular/core';
import { Router } from '@angular/router';

import { profileSlug } from '@shared/account/profile-slug';
import { StoreProfileView } from '@shared/store-sections/account/store-profile-view';
import { StoreShell } from '@shared/store-shell/store-shell';
import { signedInPage } from './signed-in';
import { provideStoreAccount } from '@shared/account/store-account';

/** La cuenta del cliente en `/profile/su-nombre`. */
@Component({
  selector: '__PREFIX__-profile',
  imports: [StoreShell, StoreProfileView],
  providers: [provideStoreAccount()],
  template: `
    <__PREFIX__-store-shell [fit]="true">
      <__PREFIX__-store-profile-view [hint]="hint()" (named)="name.set($event)" />
    </__PREFIX__-store-shell>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Profile {
  private readonly location = inject(Location);
  private readonly router = inject(Router);
  private readonly page = signedInPage('/profile');
  protected readonly hint = this.page.hint;
  protected readonly name = signal('');

  constructor() {
    // La dirección lleva el nombre. Se pone al terminar de navegar: antes, el router la volvería a escribir sin él.
    effect(() => {
      const slug = profileSlug(this.name());
      if (this.router.currentNavigation()) return;
      if (this.page.account.customer() && slug) this.location.replaceState(`/profile/${slug}`);
    });
  }
}
