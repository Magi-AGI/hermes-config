# Inkling CP8i — ice intensity/temperature coupling

Session lesson from Inkling thermal tuning CP8i.

## User intent

When tuning ice in a heat-driven ink simulation, treat statements like:

> there should be a relation between the ice's intensity and its temperature
> the dissipation of the ice should correspond to the diffusion of heat into the ice

as a modeling correction, not just wording. The ice channel should not visibly fade, blur, or lose obstacle footprint for non-thermal reasons if the design says ice loss is heat-driven.

## Durable modeling pattern

For solid/cold inks whose persistence should correspond to temperature:

1. Keep formation cold as a one-shot event:
   - painted ice stamps the min/cold temperature at injection;
   - frozen/grown ice may consume/remove heat proportional to actual water->ice conversion.
2. Do **not** make existing ice a continuous cold source/emitter unless explicitly requested.
3. Make post-formation ice loss thermally driven:
   - heat diffusion/conduction raises the ice cell temperature;
   - the melt transition consumes ice into water only when local heat exceeds melt threshold;
   - melt is capped by available heat budget (`excess / heatCost`) and pays latent heat (`heat -= converted * heatCost`).
4. Remove independent non-thermal intensity changes for the solid ice channel:
   - passive dissipation/half-life should be near-persistent or disabled;
   - viscosity/diffusion should be zero if blur/spread would soften local ice intensity or erode obstacle footprint without heat;
   - advection should remain zero for solid ice unless the design says ice chunks should move with fluid.

## Verification pattern

Use composed kernel/runtime tests rather than isolated source assertions only:

- Dispatch the real heat diffusion/conduction kernel with hot neighbors and a cold ice/obstacle center cell.
- Verify heat reaches the ice cell even when it is in the obstacle mask, if the model says conduction ignores obstacles.
- Then dispatch the real thermal interaction/melt pass on the diffused heat.
- Assert:
  - ice decreased;
  - water increased by the same amount;
  - heat decreased by latent heat cost;
  - heat lands back near the melt threshold when the heat budget is spent.
- Add a negative test where no heat flows in and cold ice remains unchanged.

## Review checklist

Ask reviewers explicitly:

- Is there any remaining path where ice concentration visibly changes without heat/temperature? Check passive dissipation, per-ink viscosity/diffusion, advection, authored reaction matrices, and clearing behaviors.
- Did the change accidentally make ice a standing cold source? It should not if the intended model is formation cold + heat-driven melt.
- Are previous thermal semantics preserved (e.g. steam hot default, gentle steam condensation, freeze one-shot heat cost)?
- Is any near-persistent sentinel value project-local convention only? If so, note that an explicit no-passive-dissipation mode would be cleaner future work, but avoid broad engine refactors in a narrow tuning slice.
