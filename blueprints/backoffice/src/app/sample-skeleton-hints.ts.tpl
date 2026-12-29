import type { Injector } from '@angular/core';

import type { SkeletonHints } from '@core/skeleton/skeleton-hints.store';
import { InMemoryCustomersService } from '@features/customers/services/in-memory-customers.service';
import { isNoReply } from '@features/mail/no-reply';
import { InMemoryInboxService } from '@features/mail/services/in-memory-inbox.service';
import { InMemoryReportsService } from '@features/metrics/services/in-memory-reports.service';
import { businessToday } from '@features/metrics/report-range';
import { InMemoryUsersService } from '@features/users/in-memory-users.service';
import { permissionModule } from '@features/users/permission-appearance';
import { InMemoryChatsService } from '@shared/inbox/in-memory-chats.service';
import { InMemoryOrdersService } from '@shared/orders/in-memory-orders.service';
import { InMemoryProductsService } from '@shared/products/in-memory-products.service';
import { totalStock } from '@shared/products/products.service';
import { dialedPhone } from '@shared/utils/format-phone-number';
import { hintsOf } from '@shared/utils/skeleton-rows';

/** Una región como la manda el API: `lista` = cuántas filas; `lista:fila:campo` = la forma de un texto, número, o 1/0. */
export function region(lists: Readonly<Record<string, readonly object[]>>): Record<string, number | string> {
  return Object.assign({}, ...Object.entries(lists).map(([list, rows]) => hintsOf(list, rows)));
}

/**
 * Las pistas del skeleton que la sesión de ejemplo entrega al entrar, calculadas de los datos de ejemplo. Es la referencia
 * de lo que tu API debe mandar en `skeletonHints` para que la primera carga de cada pantalla ya mida lo que va a llegar.
 */
export async function sampleSkeletonHints(injector: Injector): Promise<SkeletonHints> {
  const orders = injector.get(InMemoryOrdersService);
  const products = injector.get(InMemoryProductsService);
  const customers = injector.get(InMemoryCustomersService);
  const users = injector.get(InMemoryUsersService);
  const chats = injector.get(InMemoryChatsService);
  const inbox = injector.get(InMemoryInboxService);
  const today = businessToday();

  const [orderPage, popularity, review, , customerPage, subscriberPage, userPage, roles, permissions, chatList, mail, report] = await Promise.all([
    orders.list('', 0, 10),
    orders.popularity(),
    orders.list('review', 0),
    products.load(),
    customers.list('', 0, 10),
    customers.subscribers('', 0, 10),
    users.users(0, { q: '', status: '', role: '' }, 10),
    users.roles(),
    users.permissions(),
    chats.list(''),
    inbox.list('', 0),
    injector.get(InMemoryReportsService).sales(today, today),
  ]);

  const catalog = [...products.products()].sort((a, b) => Number(!a.type) - Number(!b.type) || (a.type ?? '').localeCompare(b.type ?? ''));
  const stocks = catalog.map((product) => totalStock(product));
  const visible = catalog.filter((product) => product.published).length;
  const modules = [...new Set(permissions.map((permission) => permissionModule(permission.code)))];
  const top = roles.reduce((best, role) => (role.permissions.length > best.permissions.length ? role : best), roles[0]!);
  const system = roles.filter((role) => role.isSystem).length;
  const summary = userPage.summary;

  return {
    orders: region({
      rows: orderPage.items.map((order) => ({ number: String(order.number), name: order.name, email: order.email, total: order.total, createdAt: Date.parse(order.createdAt) || 0, status: ['pending', 'review', 'approved', 'rejected', 'cancelled'].indexOf(order.status), store: order.channel === 'store' })),
      summary: orderPage.summary ? [orderPage.summary] : [],
    }),
    products: region({
      rows: catalog.map((product) => ({ name: product.name, brand: product.brand ?? '', category: product.category ?? '', type: product.type ?? '', price: product.price, featured: product.featured, size: product.sizes.map((entry) => entry.size).join(' · '), stock: totalStock(product), published: product.published, photo: product.images.length > 0 })),
      summary: [{ total: catalog.length, visible, hidden: catalog.length - visible, units: stocks.reduce((sum, stock) => sum + stock, 0), soldOut: stocks.filter((stock) => stock === 0).length, low: stocks.filter((stock) => stock > 0 && stock <= 3).length }],
    }),
    customers: region({
      rows: customerPage.items.map((row) => ({ name: row.name || row.email, email: row.email, phone: row.phone, phoneText: row.phone ? dialedPhone(row.phone).text : '', city: [row.city, row.region].filter(Boolean).join(', '), orders: row.orders, spent: row.spent, since: Date.parse(row.since) || 0 })),
      subscribers: subscriberPage.items.map((row) => ({ email: row.email, at: Date.parse(row.at) || 0, welcomed: row.welcomed, account: row.account })),
      summary: [customerPage.summary],
    }),
    users: region({
      rows: userPage.items.map((user) => ({ name: user.name, email: user.email, roles: (user.roleNames ?? []).join(', '), active: user.active })),
      summary: summary ? [{ total: summary.total, active: summary.active, administrators: summary.administrators }] : [],
      roles: summary ? summary.roles.map((role) => ({ name: role.name })) : [],
    }),
    roles: region({
      rows: roles.map((role) => ({ name: role.name, code: role.id, permissions: role.permissions.length, isSystem: role.isSystem, color: role.color, icon: role.icon })),
      summary: [{ total: roles.length, system, custom: roles.length - system, permissions: permissions.length, most: top?.permissions.length ?? 0, mostName: top?.name ?? '' }],
    }),
    permissions: region({
      rows: permissions.map(({ name, code }) => ({ name, code, module: permissionModule(code) })),
      summary: [{ total: permissions.length, modules: modules.length, moduleNames: modules.join(', '), read: permissions.filter((item) => item.code.endsWith('.read')).length, write: permissions.filter((item) => /\.(manage|write)$/.test(item.code)).length }],
    }),
    conversations: region({
      rows: chatList.map((chat) => ({ name: chat.name, preview: chat.preview, count: chat.count ?? 0, at: Date.parse(chat.lastAt) || 0, support: chat.from === 'support', status: ['open', 'pending', 'resolved'].indexOf(chat.status), unread: chat.unread })),
    }),
    mail: region({
      rows: mail.items.map((item) => ({ name: item.name || item.email, subject: item.subject, snippet: item.snippet, at: Date.parse(item.at) || 0, out: item.direction === 'out', auto: isNoReply(item.email), unread: item.unread })),
    }),
    metrics: region({ summary: [report.sales], brand: report.breakdown?.brand ?? [], category: report.breakdown?.category ?? [], type: report.breakdown?.type ?? [], days: report.days, products: report.products, statuses: report.statuses, inventory: report.inventory ?? [] }),
    notifications: region({
      waiting: review.items.map((order) => ({ number: String(order.number), name: order.name, total: order.total, uploadedAt: Date.parse(order.receiptUploadedAt ?? '') || 0 })),
      today: popularity.today.map(({ name, likes }) => ({ name, likes })),
      week: popularity.week.map(({ name, likes }) => ({ name, likes })),
      summary: [{ waiting: review.total, amount: review.summary?.reviewAmount ?? 0, today: popularity.today[0]?.likes ?? 0, todayName: popularity.today[0]?.name ?? '', week: popularity.week[0]?.likes ?? 0, weekName: popularity.week[0]?.name ?? '' }],
    }),
  };
}
