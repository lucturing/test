require 'rails_helper'
include GraphQL::TestHelpers

RSpec.describe Engagement::UserEngagementUpdater, :include_vault_client do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:subject) { described_class.new(user: user) }

  describe '#process' do
    let!(:new_tx) do
      create :tran,
             card: create(:card, user: user, account: account),
             account: account
    end
    it 'creates new engagement profiles' do
      expect { subject.process }.to change { user.reload.engagement_profile }
        .from(nil)
        .to(a_kind_of(EngagementProfile))
    end

    it 'updates existing engagement profiles' do
      Timecop.freeze(2.days.ago.beginning_of_day) do
        user.create_engagement_profile
      end

      Timecop.freeze(Time.current.beginning_of_minute) do
        expect { subject.process }.to(
          change { user.engagement_profile.reload.updated_at }
            .from(2.days.ago.beginning_of_day)
            .to(Time.current)
        )
      end
    end

    context 'error updating engagement profile' do
      before do
        allow_any_instance_of(EngagementProfile).to receive(:update) { false }
      end

      it 'creates an error log' do
        expect { subject.process }.to(change { ErrorLog.count }.from(0).to(1))
        expect(ErrorLog.last).to have_attributes(
          location: "#{described_class.name}#perform",
          message: 'Could not update user EngagementProfile',
          data: {
            user_id: user.id,
            engagement_profile_id: user.engagement_profile&.id,
            errors: []
          }.stringify_keys
        )
      end
    end

    context 'app review request' do
      let!(:bank) { account.bank }
      let!(:bank_profile) do
        create :engagement_profile,
               source: bank,
               total_goal_balance: 100_00,
               current_bill_reserve_balance: 10_00,
               monthly_avg_tx_count: 5,
               monthly_avg_card_spend: 150_00
      end
      let!(:engagement_record) do
        create :engagement_profile,
               source: user,
               current_bill_reserve_balance: 60_000_00
      end

      context 'if the user has not been prompted to review' do
        before do
          AppReviewRequest.destroy_all
          allow_any_instance_of(Engagement::UserCalculator).to receive(
            :update_profile
          ) { true }
          allow_any_instance_of(Engagement::UserCalculator).to receive(
            :engagement_record
          ) { engagement_record }
        end

        it 'creates a new app request' do
          expect { subject.process }.to change {
            AppReviewRequest.where(user_id: user.id).count
          }.by(1)
        end
      end

      context 'if the user has already been prompted to review' do
        let!(:review_request) { create(:app_review_request, user_id: user.id) }

        it 'does not create a new app request' do
          expect { subject.process }.to_not change(AppReviewRequest, :count)
        end
      end
    end
  end
end
