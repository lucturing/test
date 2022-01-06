ProductTest.create(
  name: 'funding_flow_v3',
  description: 'Testing streamlined fund account flow',
  assignment_method: :even_odd,
  scope: :account,
  variants: %w[control test],
  starts_on: Date.current
)
ProductTest.find_by(name: 'funding_flow_v2').update!(ends_on: Date.yesterday)
