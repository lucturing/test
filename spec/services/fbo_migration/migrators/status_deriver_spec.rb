require 'rails_helper'

RSpec.describe FboMigration::Migrators::StatusDeriver do
  let_it_be(:user) { create :user, :with_partner }
  let_it_be(:fbo_account) { create :account, :fbo, owners: [user] }
  let_it_be(:miser_account) do
    create :account, :miser, owners: [user], migrated_to: fbo_account
  end

  describe '#process' do
    context 'with status started' do
      context 'when partner has not started their half'
      context 'when partner has completed their half'
    end

    context 'with status funding_started' do
      context 'when partner has not started or completed funding'
      context 'when partner has completed funding'
    end
  end
end
