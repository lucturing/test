require 'rails_helper'

RSpec.describe FboMigration::Accounts::ApplicationChecker,
               :include_vault_client do
  let(:primary_user) { create :user, :with_partner }
  let(:partner) { primary_user.partner }
  let(:subject) do
    described_class.new(
      account_application: account_application, team_id: team.id
    )
  end

  let!(:old_team) do
    create :team,
           members: [primary_user, partner],
           accounts: [create(:account, bank_client: :miser)],
           migrated_to: team
  end
  let(:team) { create :team, members: [primary_user, partner] }

  let(:account_application) do
    create :account_application,
           bank_client: :fbo,
           tp_id: 'tp123',
           user_ids: [primary_user.id, partner.id]
  end

  before { old_team.accounts.first.start_migration_to! }

  describe '#process' do
    let(:account) { create :account }
    let!(:admin) { create :system_account_admin }

    describe 'success' do
      context 'application approval' do
        let(:tp_apply_status) { Treasury::Utils::APPROVED_STATUS }
        it 'creates an account for the users on the application' do
          expect { subject.process }.to change {
            primary_user.accounts.count
          }.by(1)
        end

        it 'assigns the account the correct info' do
          subject.process
          expect(subject.account).to have_attributes(
            users: [primary_user, partner],
            tp_id: 'tp-account-id',
            status: Treasury::Utils::APPROVED_STATUS,
            team: team
          )
        end

        it 'does not set the old team to feature limited' do
          expect { subject.process }.to(
            change { old_team.reload.feature_limited }.from(false).to(true)
          )
        end
      end

      context 'application pending' do
        let(:tp_apply_status) { 'pending' }
        let(:tp_account_id) { nil }

        it 'does not create an account' do
          expect { subject.process }.to_not change { Account.count }
        end

        it 'does not notify the SRE escalation' do
          expect(Canary::Escalations::Sre).to_not receive(:notify)
          subject.process
        end

        it 'does not set the old team to feature limited' do
          expect { subject.process }.to_not(
            change { old_team.reload.feature_limited }.from(false)
          )
        end
      end

      context 'application rejection' do
        let(:tp_apply_status) { Treasury::Utils::REJECTED_STATUS }

        it 'does not create an account' do
          expect { subject.process }.to_not change { Account.count }
        end

        it 'notifies the SRE escalation' do
          expect(Canary::Escalations::Sre).to receive(:notify).with(
            'FBO account received status rejected for existing Miser users',
            { account_application_id: account_application.id }
          )
          subject.process
        end

        it 'does not set the old team to feature limited' do
          expect { subject.process }.to_not(
            change { old_team.reload.feature_limited }.from(false)
          )
        end
      end

      context 'application manual review' do
        let(:tp_apply_status) { Treasury::Utils::MANUAL_REVIEW }

        it 'does not create an account' do
          expect { subject.process }.to_not change { Account.count }
        end

        it 'notifies the SRE escalation' do
          expect(Canary::Escalations::Sre).to receive(:notify).with(
            'FBO account received status manual_review for existing Miser users',
            { account_application_id: account_application.id }
          )
          subject.process
        end

        it 'does not set the old team to feature limited' do
          expect { subject.process }.to_not(
            change { old_team.reload.feature_limited }.from(false)
          )
        end
      end
    end
  end
end
