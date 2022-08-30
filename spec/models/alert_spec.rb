# == Schema Information
#
# Table name: alerts
#
#  id           :bigint           not null, primary key
#  actioned_at  :datetime
#  context      :string           default("informative")
#  deleted_at   :datetime
#  dismissed_at :datetime
#  event        :string           not null
#  expired_at   :datetime
#  expires_at   :datetime
#  meta         :jsonb            not null
#  read_at      :datetime
#  source_type  :string
#  subtitle     :string
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  source_id    :integer
#  team_id      :integer
#  user_id      :integer          not null
#
# Indexes
#
#  index_alerts_on_actioned_at                (actioned_at)
#  index_alerts_on_dismissed_at               (dismissed_at)
#  index_alerts_on_event                      (event)
#  index_alerts_on_expired_at                 (expired_at)
#  index_alerts_on_expires_at                 (expires_at)
#  index_alerts_on_source_id_and_source_type  (source_id,source_type)
#  index_alerts_on_user_id                    (user_id)
#  index_alerts_on_user_id_and_team_id        (user_id,team_id)
#

require 'rails_helper'

RSpec.describe Alert, type: :model do
  let(:alert) { create(:alert) }
  let(:nowish) { Time.current.beginning_of_minute }

  describe 'scopes' do
    let!(:alert) { create :alert, :actionable }
    let!(:deleted_alert) { create :alert, :actionable, :deleted }
    let!(:dismissed_alert) { create :alert, :actionable, :dismissed }
    let!(:actioned_alert) { create :alert, :actionable, :actioned }
    let!(:read_alert) { create :alert, :actionable, :read }
    let!(:expired_alert) { create :alert, :actionable, :expired }

    let!(:informative_alert) { create :alert, :informative }
    let!(:read_informative_alert) { create :alert, :informative, :read }
    let!(:expired_informative_alert) { create :alert, :informative, :expired }
    let!(:deleted_informative_alert) { create :alert, :informative, :deleted }

    describe '#todo' do
      it 'returns all undeleted, unactioned, undismissed, unexpired "actionable" alerts' do
        expect(described_class.todo).to contain_exactly(alert, read_alert)
      end
    end

    describe '#fyi' do
      it 'returns all undeleted "informative" alerts, along with "actionable" alerts that are unactioned, undismissed, and unexpired' do
        expect(described_class.fyi).to contain_exactly(
          dismissed_alert,
          actioned_alert,
          informative_alert,
          read_informative_alert
        )
      end
    end
  end

  describe '#status' do
    it 'returns the correct derived status based on the timestamps' do
      expect(alert.status).to eq 'active'

      alert.actioned_at = Time.current
      expect(alert.status).to eq 'actioned'
      alert.actioned_at = nil

      alert.dismissed_at = Time.current
      expect(alert.status).to eq 'dismissed'
      alert.dismissed_at = nil

      # read_at can exist but should not affect status
      alert.read_at = Time.current
      expect(alert.status).to eq 'active'
      alert.read_at = nil

      alert.deleted_at = Time.current
      expect(alert.status).to eq 'deleted'
      alert.deleted_at = nil

      alert.expired_at = Time.current
      expect(alert.status).to eq 'expired'
      alert.expired_at = nil
    end
  end

  describe '#dismiss!' do
    it 'dismisses the alert' do
      expect(alert.dismissed_at).to eq nil
      expect(alert.dismiss!)
      expect(alert.dismissed_at).to_not eq nil
    end

    it 'sets the "read_at" timestamp if unset' do
      Timecop.freeze(nowish) do
        read_alert = create :alert, :actionable, read_at: 1.day.ago
        expect do
          alert.dismiss!
          read_alert.dismiss!
        end.to(
          change { [alert.read_at, read_alert.read_at] }
            .from([nil, 1.day.ago])
            .to([nowish, 1.day.ago])
        )
      end
    end
  end

  describe '#action!' do
    it 'actions the alert' do
      expect(alert.actioned_at).to eq nil
      expect(alert.action!)
      expect(alert.actioned_at).to_not eq nil
    end

    it 'sets the "read_at" timestamp if unset' do
      Timecop.freeze(nowish) do
        read_alert = create :alert, :actionable, read_at: 1.day.ago
        expect do
          alert.action!
          read_alert.action!
        end.to(
          change { [alert.read_at, read_alert.read_at] }
            .from([nil, 1.day.ago])
            .to([nowish, 1.day.ago])
        )
      end
    end
  end

  describe '#read!' do
    it 'marks the alert read' do
      expect(alert.read_at).to eq nil
      expect(alert.read!)
      expect(alert.read_at).to_not eq nil
    end

    it 'does not overwrite existing timestamps' do
      alert.update(read_at: 2.days.ago)

      expect { alert.read! }.to_not(change { alert.reload.read_at })
    end
  end

  describe '#delete!' do
    it 'deletes the alert' do
      expect(alert.deleted_at).to eq nil
      expect(alert.delete!)
      expect(alert.deleted_at).to_not eq nil
    end

    it 'sets the "read_at" timestamp if unset' do
      Timecop.freeze(nowish) do
        read_alert = create :alert, :actionable, read_at: 1.day.ago
        expect do
          alert.delete!
          read_alert.delete!
        end.to(
          change { [alert.read_at, read_alert.read_at] }
            .from([nil, 1.day.ago])
            .to([nowish, 1.day.ago])
        )
      end
    end
  end

  describe '#set_long_range_expiration' do
    it 'sets the default expiration to next year' do
      a = build(:alert)
      expect(a.expires_at).to eq nil
      a.save!
      expect(a.expires_at).to eq 1.year.from_now.end_of_day
    end
  end

  describe '#set_context' do
    context 'event is a todo' do
      let(:alert) { build(:alert, event: :overdrawn_reminder) }

      it 'sets the context to "actionable"' do
        expect(alert.context).to eq 'informative'
        alert.save!
        expect(alert.context).to eq 'actionable'
      end
    end

    context 'event is not a todo' do
      let(:alert) { build(:alert, event: :not_a_todo) }

      it 'leaves the context as "informative"' do
        expect(alert.context).to eq 'informative'
        alert.save!
        expect(alert.context).to eq 'informative'
      end
    end
  end
end
