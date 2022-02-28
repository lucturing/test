ProductTest.create(
  name: 'funding_flow_v5',
  description: 'Testing streamlined fund account flow',
  assignment_method: :multivariant,
  scope: :account,
  variants: %w[control test_a test_b],
  starts_on: Date.current
)
ProductTest.find_by(name: 'funding_flow_v4').update!(ends_on: Date.yesterday)
