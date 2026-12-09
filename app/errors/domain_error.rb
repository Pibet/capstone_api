# Kegagalan aturan domain yang perlu diterjemahkan ke HTTP oleh error handler.
# Service melempar error ini tanpa tahu status HTTP-nya — pemetaan ada di
# ApiErrorHandling.
class DomainError < StandardError
  attr_reader :details

  def initialize(message = nil, details: {})
    super(message)
    @details = details
  end
end
