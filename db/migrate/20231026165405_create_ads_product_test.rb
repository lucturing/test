class CreateAdsProductTest < ActiveRecord::Migration[7.0]
  def change
    ProductTest.create(
      name: 'zeta_ads_v1',
      description: 'Testing copy of Zeta ads',
      assignment_method: :even_odd,
      scope: :account,
      variants: %w[control test],
      starts_on: Date.current
    )
  end
end
