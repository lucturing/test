ProductTest.create(
  name: 'funding_flow_v2',
  description: 'Testing streamlined fund account flow',
  assignment_method: :even_odd,
  scope: :account,
  variants: %w[control test],
  starts_on: Date.current
)
