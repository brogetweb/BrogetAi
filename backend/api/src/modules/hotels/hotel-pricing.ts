import { toPaise, toRupees } from '../bus/bus-pricing';

export { toPaise, toRupees };

/** Broget fee on the hotel price (which already has the hotel's own tax), with GST on that fee only. Same rule as buses. */
export const HOTEL_MARKUP_PCT = 4;
export const HOTEL_MARKUP_GST_PCT = 18;

export function priceHotel(netFarePaise: number) {
  const markupPaise = Math.round((netFarePaise * HOTEL_MARKUP_PCT) / 100);
  const gstPaise = Math.round((markupPaise * HOTEL_MARKUP_GST_PCT) / 100);
  return { netFarePaise, markupPaise, gstPaise, totalPaise: netFarePaise + markupPaise + gstPaise };
}
