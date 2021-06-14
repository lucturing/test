require 'rails_helper'

RSpec.describe AccountApplications::Updater do
  let(:primary_user) { create :user, :with_partner }
  let(:partner) { primary_user.partner }
  let(:subject) do
    described_class.new(account_application: account_application)
  end
  let(:account_application) do
    create :account_application,
           tp_id: 'tp123', user_ids: [primary_user.id, partner.id]
  end
  let(:treasury_response) do
    Vault::Responses::TreasuryPrime.new(
      OpenStruct.new(
        { status: 200, body: { account_id: 'abc123', status: status }.to_json }
      )
    )
  end

  before do
    allow_any_instance_of(Vault::Client).to receive_message_chain(
      :apply_api,
      :get
    ).and_return(treasury_response)
  end

  describe '#process' do
    pending

    describe 'success' do
      let(:account) { create :account }
      let(:status) { 'approved' }
      let!(:admin) { create :system_account_admin }

      before do
        expect(subject).to receive(
          :create_account_from_approval
        ).and_return account
      end

      describe 'notifications' do
        context 'users have not received onboarding alerts/notifications' do
          it 'creates onboarding events' do
            expect { subject.process }.to(
              change do
                [
                  primary_user.alerts.where(
                    event: Activity::Accounts::Approved::EVENT
                  ).count,
                  primary_user.alerts.where(
                    event: Activity::Accounts::Approved::EVENT
                  ).count,
                  partner.alerts.where(
                    event: Activity::Accounts::Approved::EVENT
                  ).count,
                  primary_user.alerts.where(
                    event: Activity::Goals::CreateFirstGoal::EVENT
                  ).count,
                  partner.alerts.where(
                    event: Activity::Goals::CreateFirstGoal::EVENT
                  ).count
                ]
              end.from([0, 0, 0, 0, 0]).to([1, 1, 1, 1, 1])
            )
          end
        end

        context 'user has received a Activity::Users::PartnerClaimed event' do
          let!(:partner_claimed) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Users::PartnerClaimed::EVENT
          end

          it 'creates only a Activity::Accounts::Approved event' do
            expect { subject.process }.to(
              change do
                [
                  primary_user.alerts.where(
                    event: Activity::Users::PartnerClaimed::EVENT
                  ).count,
                  primary_user.alerts.where(
                    event: Activity::Accounts::Approved::EVENT
                  ).count,
                  partner.alerts.where(
                    event: Activity::Accounts::Approved::EVENT
                  ).count
                ]
              end.from([1, 0, 0]).to([1, 1, 1])
            )
          end
        end

        context 'user already has onboarding events' do
          let!(:partner_claimed) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Users::PartnerClaimed::EVENT
          end

          let!(:primary_approved) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Accounts::Approved::EVENT
          end

          let!(:partner_approved) do
            create :activity_event,
                   user: partner, event: Activity::Accounts::Approved::EVENT
          end

          let!(:primary_goal) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Goals::CreateFirstGoal::EVENT
          end

          let!(:partner_goal) do
            create :activity_event,
                   user: partner, event: Activity::Goals::CreateFirstGoal::EVENT
          end

          it 'creates no events' do
            expect { subject.process }.to_not(
              change { [primary_user.alerts.count, partner.alerts.count] }
            )
          end
        end
      end

      pending
    end

    describe 'rejection' do
      pending
    end

    describe 'manual review' do
      pending
    end

    describe '#create_account_from_approval' do
      pending
    end
  end
end
