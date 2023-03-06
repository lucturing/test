class AddAffirmFeature < ActiveRecord::Migration[6.1]
  def change
    UserFeature.create_or_find_by(
      name: UserFeature::AFFIRM,
      description: 'Allows a user to interact with Affirm in-app'
    )
  end
end
