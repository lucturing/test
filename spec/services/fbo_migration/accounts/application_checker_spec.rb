require 'rails_helper'

RSpec.describe FboMigration::Accounts::ApplicationChecker do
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

  let(:fbo_client) do
    instance_double(
      'Vault::Client',
      account_api:
        instance_double(
          'Vault::Interfaces::Treasury::Account',
          get: account_response
        ),
      apply_api:
        instance_double(
          'Vault::Interfaces::Treasury::Apply',
          get: apply_response
        )
    )
  end

  before do
    old_team.accounts.first.start_migration_to!
    allow(Vault::Client).to receive(:new).with(
      context: Vault::Client::TP_FBO_KEY
    ).and_return(fbo_client)
  end

  describe '#process' do
    let(:account) { create :account }
    let!(:admin) { create :system_account_admin }
    let(:apply_response) do
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: { status: status, account_id: 'tp_account_id' }.to_json
        )
      )
    end

    let(:account_response) do
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: {
            id: 'tp_account_id',
            account_number: 123_456_789,
            available_balance: 0,
            name: primary_user.first_name,
            funded: false,
            locked: false,
            status: status,
            account_type: 'joint checking'
          }.to_json
        )
      )
    end

    describe 'success' do
      context 'application approval' do
        let(:status) { Treasury::Utils::APPROVED_STATUS }
        it 'creates an account for the users on the application' do
          expect { subject.process }.to change {
            primary_user.accounts.count
          }.by(1)
        end

        it 'assigns the account the correct info' do
          subject.process
          expect(subject.account).to have_attributes(
            users: [primary_user, partner],
            tp_id: 'tp_account_id',
            status: Treasury::Utils::APPROVED_STATUS,
            team: team
          )
        end
      end

      context 'application rejection' do
        let(:status) { Treasury::Utils::REJECTED_STATUS }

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
      end

      context 'application manual review' do
        let(:status) { Treasury::Utils::MANUAL_REVIEW }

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
      end
    end
  end
end
