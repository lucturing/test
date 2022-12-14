require 'rails_helper'

RSpec.describe Mailchimp::AppReviewRequester do
  let!(:user) { create(:user, pfm_user: create(:pfm_user)) }
  let!(:account) { create(:account) }
  let!(:ownership) { create(:account_ownership, user: user, account: account) }
  let(:journey_name) { 'app_review_request' }
  let(:mail_obj) do
    Mailchimp::Journeys.new(user: user, journey_name: journey_name)
  end
  let!(:device_token) do
    create(
      :device_token,
      user_id: user.id,
      platform: 'ios',
      created_at: 1.days.ago
    )
  end

  let(:process) { described_class.new(user: user).process }

  it 'has the correct journey name' do
    expect(described_class::APP_REVIEW_JOURNEY_NAME).to eq journey_name
  end

  describe '#process' do
    context 'when user has no app review requests' do
      it 'does not process the journey' do
        expect(mail_obj).not_to receive(:process)
        process
      end
    end

    context 'when user has an app review request' do
      let!(:existing_request) { create(:app_review_request, user_id: user.id) }

      context 'when user has a device token' do
        it 'records the modality' do
          process
          expect(existing_request.reload.modality).to eq 'ios'
        end
      end

      context 'when the user has no device token' do
        before { device_token.destroy }
        it 'records modality based on analytics events' do
          user.analytics_events.create(
            source: 'ios',
            target: 'system',
            name: 'new-user-session',
            data: {
              'app_version' => '6.6.6'
            }
          )
          process
          expect(existing_request.reload.modality).to eq 'ios'
        end
      end

      it 'processes the journey' do
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: journey_name
        ).and_return mail_obj
        process
        expect(existing_request.reload.processed_at).to be_present
      end

      context 'when user has no open accounts' do
        before { account.update(status: 'closed') }

        it 'updates the request with processing errors' do
          process
          reloaded_request = existing_request.reload
          expect(reloaded_request.processing_errors).to eq(
            'user has no open accounts'
          )
          expect(reloaded_request.processed_at).to be_present
        end
      end

      context 'when user has one or more locked accounts' do
        before { account.update(zeta_locked_at: 1.minutes.ago) }

        it 'updates the request with processing errors' do
          process
          reloaded_request = existing_request.reload
          expect(reloaded_request.processing_errors).to eq(
            'user has one or more locked accounts'
          )
          expect(reloaded_request.processed_at).to be_present
        end

        it 'does not process the journey' do
          expect(mail_obj).not_to receive(:process)
          process
        end
      end
    end
  end
end
