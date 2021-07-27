require 'rails_helper'

RSpec.describe FboMigration::Migrators::Settings do
  let_it_be(:user) { create :user, :with_partner }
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

    context 'without a completed FBO opt-in' do
      it 'fails', :aggregate_failures do
        expect(subject.migrate!).to be false
        expect(subject.errors.map(&:to_s)).to eq [
             FboMigration::Error.new(
               "User #{user.id} has not opted-in to FBO migration"
             ).to_s
           ]
      end
    end

    context 'with a completed FBO opt-in' do
      let_it_be(:migration) do
        user.create_fbo_pending_migration!(
          ssn_last_4: '4321',
          ssn_token: 'tkn_4321',
          account: miser_account,
          status: 'move_money_started'
        )
      end
      let_it_be(:partner_migration) do
        user.partner.create_fbo_pending_migration!(
          ssn_last_4: '1234',
          ssn_token: 'tkn_1234',
          account: miser_account,
          status: 'partner_funding_completed'
        )
      end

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
end
