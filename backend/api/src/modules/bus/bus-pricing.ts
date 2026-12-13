/** Broget fee on the bus operator fare, with GST on that fee only. Same rule as domestic flights. */
export const BUS_MARKUP_PCT = 4;
export const BUS_MARKUP_GST_PCT = 18;

export const toPaise = (rupees: unknown) => Math.round((Number(rupees) || 0) * 100);
export const toRupees = (paise: number) => Math.round(paise) / 100;

export function priceBus(netFarePaise: number) {
  const markupPaise = Math.round((netFarePaise * BUS_MARKUP_PCT) / 100);
  const gstPaise = Math.round((markupPaise * BUS_MARKUP_GST_PCT) / 100);
  return { netFarePaise, markupPaise, gstPaise, totalPaise: netFarePaise + markupPaise + gstPaise };
}
