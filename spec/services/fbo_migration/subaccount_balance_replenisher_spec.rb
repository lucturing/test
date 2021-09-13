require 'rails_helper'

RSpec.describe FboMigration::SubaccountBalanceReplenisher do
  let!(:user) { create :user, :with_partner }
  let!(:miser_account) { create :account, :miser, owners: [user, user.partner] }
  let(:old_goals) do
    [
      create(
        :goal,
        nickname: 'Barn Remodel',
        account: miser_account,
        archived_at: 2.days.ago,
        balance_in_cents_at_close: 200_00
      ),
      create(
        :goal,
        nickname: 'I Want a Pony',
        account: miser_account,
        archived_at: 2.days.ago,
        balance_in_cents_at_close: 400_00
      ),
      create(
        :goal,
        nickname: 'Bunny Food',
        account: miser_account,
        archived_at: 2.days.ago,
        balance_in_cents_at_close: 50_00
      ),
      create(
        :goal,
        nickname: 'Hopes & Dreams',
        account: miser_account,
        archived_at: Date.parse('03-15-2020'),
        balance_in_cents_at_close: 250_00
      )
    ]
  end

  let!(:new_goals) do
    [
      create(
        :goal,
        nickname: 'Barn Remodel',
        account: fbo_account,
        migrated_from: old_goals.first
      ),
      create(
        :goal,
        nickname: 'I Want a Pony',
        account: fbo_account,
        migrated_from: old_goals.second
      ),
      create(
        :goal,
        nickname: 'Bunny Food',
        account: fbo_account,
        migrated_from: old_goals.third
      )
    ]
  end

  let!(:fbo_account) do
    create :account,
           :fbo,
           owners: [user, user.partner],
           migrated_from: miser_account
  end

  subject { described_class.new(account: miser_account) }

  describe '#process' do
    context 'account balance is sufficient to replenish all goals' do
      it 'is successful' do
        expect(subject.process).to be true
      end

      it 'creates a book transfer from the account to each goal' do
      end
      it 'does not attempt to replenish deactivated goals'
    end

    context 'account balance is not sufficient to replenish all goals'
    context 'account does not have a migrated_from record'
    context 'account does not have subaccounts'
  end
end
