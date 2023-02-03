require 'rails_helper'

RSpec.describe Surveys::ProductMarketFit do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  subject { described_class.new(user: user) }

  describe '#show_survey?' do
    context 'if the account does not meet funding threshold' do
      it 'returns false' do
        expect(subject.show_survey?).to eq false
      end
    end

    context 'if the account has met funding threshold' do
      before do
        account.update(
          initially_funded_at: described_class::FUNDING_THRESHOLD.days.ago
        )
      end

      it 'returns true' do
        expect(subject.show_survey?).to eq true
      end

      context 'user has been alerted recently' do
        let!(:alert) do
          create :alert,
                 user: user,
                 event: Activity::Users::PmfSurveyTriggered::EVENT
        end

        it 'returns false' do
          expect(subject.show_survey?).to eq false
        end
      end

      context 'user has been alerted un-recently lol' do
        let!(:alert) do
          create :alert,
                 updated_at: described_class::RETAKE_THRESHOLD.days.ago,
                 user: user,
                 event: Activity::Users::PmfSurveyTriggered::EVENT
        end

        it 'returns true' do
          expect(subject.show_survey?).to eq true
        end
      end

      context 'user has been alerted this year and also previously' do
        let!(:first_alert) do
          create :alert,
                 updated_at: 180.days.ago,
                 user: user,
                 event: Activity::Users::PmfSurveyTriggered::EVENT
        end

        let!(:second_alert) do
          create :alert,
                 updated_at: 120.days.ago,
                 user: user,
                 event: Activity::Users::PmfSurveyTriggered::EVENT
        end

        it 'returns false' do
          expect(subject.show_survey?).to eq false
        end
      end

      context 'user has not been alerted this year but a few times previously' do
        let!(:first_alert) do
          create :alert,
                 updated_at: 427.days.ago,
                 user: user,
                 event: Activity::Users::PmfSurveyTriggered::EVENT
        end

        let!(:second_alert) do
          create :alert,
                 updated_at: 367.days.ago,
                 user: user,
                 event: Activity::Users::PmfSurveyTriggered::EVENT
        end

        it 'returns true' do
          expect(subject.show_survey?).to eq true
        end
      end
    end
  end
end
