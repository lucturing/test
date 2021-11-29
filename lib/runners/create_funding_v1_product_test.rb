ProductTest.create(
  name: 'funding_flow_v1',
  description: 'Hi this is gonna be in preprod I need a better description',
  assignment_method: :even_odd,
  scope: :account,
  variants: %w[control test],
  starts_on: Date.current
)
