ProductTest.where(ends_on: nil).update_all(ends_on: Date.yesterday)
ProductTest.create(
  name: 'funding_flow_v6',
  description: 'Locked-down flow vs. open access to the app',
  assignment_method: :even_odd,
  scope: :account,
  variants: %w[control test_a],
  starts_on: Date.current
)
