require 'rails_helper'

RSpec.describe AlertsPresenter do
  let(:account) { create(:account, :with_team) }
  let(:active_team) { account.team }
  let(:inactive_team) do
    create :team, members: [user], archived_at: Time.current
  end
  let!(:user) { account.users.first }
  let!(:alert) { create :alert, :actionable, user: user, title: 'alert' }
  let!(:deleted_alert) do
    create :alert,
           :actionable,
           :deleted,
           user: user,
           title: 'deleted',
           source: account
  end
  let!(:dismissed_alert) do
    create :alert,
           :actionable,
           :dismissed,
           user: user,
           title: 'dismissed',
           source: create(:goal, account: account)
  end
  let!(:actioned_alert) do
    create :alert,
           :actionable,
           :actioned,
           user: user,
           title: 'actioned',
           source: create(:tran, account: account)
  end
  let!(:expired_alert) do
    create :alert,
           :actionable,
           :expired,
           user: user,
           title: 'expired',
           team: active_team
  end
  let!(:read_alert) do
    create :alert,
           :actionable,
           :read,
           user: user,
           title: 'read',
           team: active_team
  end
  let!(:informative_alert) do
    create :alert,
           :informative,
           user: user,
           title: 'informative',
           team: active_team
  end
  let!(:read_informative_alert) do
    create :alert,
           :informative,
           :read,
           user: user,
           title: 'read_informative',
           team: active_team
  end
  let!(:archived_team_alert) do
    create :alert,
           :informative,
           :read,
           user: user,
           title: 'archived_team',
           team: inactive_team
  end
  let!(:expired_informative_alert) do
    create :alert,
           :informative,
           :expired,
           user: user,
           title: 'expired_informative',
           team: active_team
  end
  let!(:deleted_informative_alert) do
    create :alert,
           :informative,
           :deleted,
           user: user,
           title: 'deleted_informative',
           team: active_team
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
               event: 'overdrawn_reminder'
      end

      it 'returns the CTA' do
        expect(presenter.present.first[:cta]).to eq 'Add funds'
      end
    end
  end

  describe 'access to alerts v2' do
    let(:presenter) do
      described_class.new(user: user, app_version: app_version)
    end
    let(:expected_presentation) do
      lambda do |alert|
        alert.reload
        {
          id: alert.id.to_s,
          title: alert.title,
          event: alert.event,
          source_id: alert.source_id,
          source_type: alert.source_type,
          dismissed_at: alert.dismissed_at,
          actioned_at: alert.actioned_at,
          expires_at: alert.expires_at,
          expired_at: alert.expired_at,
          read_at: alert.read_at,
          meta: alert.meta,
          created_at: alert.created_at,
          subtitle: alert.subtitle,
          status: alert.status,
          ids: [alert.id],
          source: alert.source,
          cta: ::Alerts::Todo.cta_for(alert),
          alert_context: alert.todo? ? 'todo' : 'fyi',
          team: alert.team,
          team_id: alert.team&.id
        }
      end
    end

    context 'when alerts v2 is unsupported' do
      let(:app_version) { nil }

      it 'returns all undeleted, unexpired, undismissed, unactioned alerts for the user' do
        expected =
          [
              alert,
              read_alert,
              informative_alert,
              read_informative_alert
            ].sort_by(&:updated_at)
            .reverse
            .map { |a| expected_presentation[a] }

        expect(presenter.present).to eq(expected)
      end
    end

    context 'when alerts v2 is supported' do
      let(:app_version) { '2.7.5' }

      it 'returns all undeleted, unexpired alerts for the user' do
        expected =
          [
              alert,
              read_alert,
              informative_alert,
              read_informative_alert,
              dismissed_alert,
              actioned_alert
            ].sort_by(&:updated_at)
            .reverse
            .map { |a| expected_presentation[a] }

        expect(presenter.present).to eq(expected)
      end

      context 'pagination' do
        it 'returns the expected alerts' do
          expect(
            described_class
              .new(user: user, page: 1, per_page: 3, app_version: app_version)
              .present
              .map { |a| a[:title] }
          ).to eq(
            [read_informative_alert, informative_alert, read_alert].map { |a|
              expected_presentation[a][:title]
            }
          )

          expect(
            described_class
              .new(user: user, page: 2, per_page: 3, app_version: app_version)
              .present
              .map { |a| a[:title] }
          ).to eq(
            [actioned_alert, dismissed_alert, alert].map { |a|
              expected_presentation[a][:title]
            }
          )
          expect(
            described_class.new(
              user: user,
              page: 3,
              per_page: 3,
              app_version: app_version
            ).present
          ).to be_empty
        end
      end
    end
  end
end
