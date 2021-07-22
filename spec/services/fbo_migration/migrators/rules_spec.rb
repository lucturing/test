require 'rails_helper'

RSpec.describe FboMigration::Migrators::Rules do
  let(:user) { create :user }
  let!(:miser_account) do
    create :account, :miser, owners: [user], migrated_to: fbo_account
  end
  let!(:fbo_account) { create :account, :fbo, owners: [user] }
  let!(:rules) { create_list :rule, 3, account_ids: [miser_account.id] }

  subject { described_class.new(user: user, from_account: miser_account) }

  describe '#migrate!' do
    let(:original_ids) { [miser_account.id.to_s] }
    let(:new_ids) { [miser_account.id.to_s, fbo_account.id.to_s] }

    it 'adds new account ids to records account_ids array' do
      expect { expect(subject.migrate!).to be true }.to(
        change { rules.map { |rule| rule.reload.account_ids } }
          .from([original_ids, original_ids, original_ids])
          .to([new_ids, new_ids, new_ids])
      )
    end
  end
end
