# == Schema Information
#
# Table name: reportable_events
#
#  id                     :bigint           not null, primary key
#  event                  :string           not null
#  event_at               :datetime         not null
#  meta                   :jsonb            not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  reportable_identity_id :integer          not null
#
# Indexes
#
#  index_reportable_events_on_event                             (event)
#  index_reportable_events_on_event_at                          (event_at)
#  index_reportable_events_on_meta                              (meta)
#  index_reportable_events_on_reportable_identity_id_and_event  (reportable_identity_id,event)
#

class PfmEvent < PfmBase
  self.table_name = 'reportable_events'
  belongs_to :pfm_identity, foreign_key: :reportable_identity_id
end
