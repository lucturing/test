require 'rails_helper'

RSpec.describe AlertsPresenter do
  let!(:user) { create :user }
  let!(:alert) { create :alert, :actionable, user: user, title: 'alert' }
  let!(:deleted_alert) do
    create :alert, :actionable, :deleted, user: user, title: 'deleted'
  end
  let!(:dismissed_alert) do
    create :alert, :actionable, :dismissed, user: user, title: 'dismissed'
  end
  let!(:actioned_alert) do
    create :alert, :actionable, :actioned, user: user, title: 'actioned'
  end
  let!(:expired_alert) do
    create :alert, :actionable, :expired, user: user, title: 'expired'
  end
  let!(:read_alert) do
    create :alert, :actionable, :read, user: user, title: 'read'
  end
  let!(:informative_alert) do
    create :alert, :informative, user: user, title: 'informative'
  end
  let!(:read_informative_alert) do
    create :alert, :informative, :read, user: user, title: 'read_informative'
  end
  let!(:expired_informative_alert) do
    create :alert,
           :informative,
           :expired,
           user: user, title: 'expired_informative'
  end
  let!(:deleted_informative_alert) do
    create :alert,
           :informative,
           :deleted,
           user: user, title: 'deleted_informative'
  end

  let!(:other_user) { create :user, :with_partner }
  let!(:other_user_alert) do
    create :alert, :actionable, user: other_user, title: 'other_alert'
  end

  describe 'cta attribute' do
    let(:presenter) { described_class.new(user: other_user) }
    context 'no CTA defined for this event' do
      it 'is null' do
        expect(presenter.present.first[:cta]).to be nil
      end
    end

    context 'a CTA is defined for this event' do
      let!(:other_user_alert) do
        create :alert,
               :actionable,
               user: other_user,
               title: 'other_alert',
               event: 'pmf_survey_triggered'
      end

      it 'returns the CTA' do
        expect(presenter.present.first[:cta]).to eq 'Share feedback'
      end
    end

    context 'a CTA referencing a partner name is defined for this event' do
      let!(:other_user_alert) do
        create :alert,
               :actionable,
               user: other_user,
               title: 'other_alert',
               event: 'goal_target_reached'
      end

      it 'returns the CTA with partner name interpolated' do
        expect(presenter.present.first[:cta]).to eq "Celebrate with #{
             other_user.partner.first_name
           }. 🥂"
      end
    end
  end

  describe 'context argument' do
    context 'when nil' do
      let(:presenter) { described_class.new(user: user) }
      it 'returns all undeleted, unexpired, undismissed alerts for the user' do
        expected =
          [
            alert,
            read_alert,
            informative_alert,
            read_informative_alert
          ].map { |a| presenter.present_single(a.reload) }

        expect(presenter.present).to contain_exactly(*expected)
      end
    end

    context 'when "todo"' do
      let(:presenter) { described_class.new(user: user, context: 'todo') }

      it 'returns all undeleted, unactioned, undismissed, unexpired "actionable" alerts for the user' do
        expected =
          [alert, read_alert].map { |a| presenter.present_single(a.reload) }

        expect(presenter.present).to contain_exactly(*expected)
      end
    end

    context 'when "fyi"' do
      let(:presenter) { described_class.new(user: user, context: 'fyi') }

      it 'returns all undeleted "informative" alerts, along with "actionable" alerts that are unactioned, undismissed, and unexpired for the user' do
        expected =
          [
            dismissed_alert,
            actioned_alert,
            informative_alert,
            read_informative_alert
          ].map { |a| presenter.present_single(a.reload) }

        expect(presenter.present).to contain_exactly(*expected)
      end
    end
  end
end
