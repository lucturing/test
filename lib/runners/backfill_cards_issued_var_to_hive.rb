Card
  .where(bank_client: 'fbo', modality: 'physical')
  .distinct(:user_id)
  .pluck(:user_id)
  .map do |id|
    Users::HiveSubscribeJob.perform_later(id: u.id, segments: ['funding'])
  end
