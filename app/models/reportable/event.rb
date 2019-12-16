class Reportable::Event < PfmBase
  self.table_name = 'reportable_events'

  belongs_to :reportable_identity, class_name: 'Reportable::Identity'

  before_save :set_event_at

  def set_event_at
    self.event_at = Time.now.utc unless event_at
  end
end