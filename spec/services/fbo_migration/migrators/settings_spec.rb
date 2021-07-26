require 'rails_helper'

RSpec.describe FboMigration::Migrators::Settings do
  let_it_be(:user) { create :user }
  let_it_be(:fbo_account) { create :account, :fbo, owners: [user] }
  let_it_be(:miser_account) do
    create :account, :miser, owners: [user], migrated_to: fbo_account
  end
  let_it_be(:goals) do
    create_list(:goal, 2, creator: user, account: miser_account)
  end
  let_it_be(:bills) do
    create_list(:bill, 2, creator: user, account: miser_account)
  end
  let_it_be(:rule) { create(:rule, account_ids: [miser_account.id]) }

  subject { described_class.new(user: user, from_account: miser_account) }

  describe '#migrate!' do
    let(:original_ids) { [miser_account.id.to_s] }
    let(:new_ids) { [miser_account.id.to_s, fbo_account.id.to_s] }
    it 'migrates all goals' do
      expect { expect(subject.migrate!).to be true }.to change {
        goals.map { |goal| goal.reload.migrated_to }
      }
    end

    it 'migrates all bills' do
      expect { expect(subject.migrate!).to be true }.to change {
        bills.map { |bill| bill.reload.migrated_to }
      }
    end

    it 'migrates all rules' do
      expect { expect(subject.migrate!).to be true }.to(
        change { rule.reload.account_ids }
          .from([miser_account.id.to_s])
          .to([miser_account.id.to_s, fbo_account.id.to_s])
      )
    end
  end
end
