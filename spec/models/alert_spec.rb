# == Schema Information
#
# Table name: alerts
#
#  id           :bigint           not null, primary key
#  actioned_at  :datetime
#  context      :string           default("informative")
#  cta          :string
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
#

require 'rails_helper'

RSpec.describe Alert, type: :model do
  let(:alert) { create(:alert) }

  describe 'validations' do
    context 'alert is actionable' do
      before { alert.update(context: :actionable, cta: nil) }

      it 'requires a CTA' do
        expect(alert.valid?).to be false
        alert.cta = 'Click me'
        expect(alert.valid?).to be true
      end
    end

    context 'alert is informative' do
      before { alert.update(context: :informative, cta: nil) }

      it 'does not require a CTA' do
        expect(alert.valid?).to be true
      end
    end
  end

  describe '#status' do
    it 'returns the correct derived status based on the timestamps' do
      expect(alert.status).to eq 'active'
      alert.actioned_at = Time.now.utc
      expect(alert.status).to eq 'actioned'
      alert.actioned_at = nil
      alert.dismissed_at = Time.now.utc
      expect(alert.status).to eq 'dismissed'
      alert.dismissed_at = nil
      alert.expired_at = Time.now.utc
      expect(alert.status).to eq 'expired'
    end
  end

  describe '#dismiss!' do
    it 'dismisses the alert' do
      expect(alert.dismissed_at).to eq nil
      expect(alert.dismiss!)
      expect(alert.dismissed_at).to_not eq nil
    end
  end

  describe '#action!' do
    it 'actions the alert' do
      expect(alert.actioned_at).to eq nil
      expect(alert.action!)
      expect(alert.actioned_at).to_not eq nil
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
end
