///|
/// Browser event bus combining a bounded MPMC queue, monotonic frame Watch, and CancelToken.
pub struct EventBus[T] {
  queue : @chan.Mpmc[T]
  frame_watch : @chan.Watch[Int64]
  mut frame_seq : Int64
  cancel : @moonsync.CancelToken
}

///|
/// Create a new `EventBus` with optional queue `capacity`.
pub fn[T] EventBus::new(capacity~ : Int32 = 128) -> EventBus[T] {
  {
    queue: @chan.Mpmc::new(capacity~),
    frame_watch: @chan.Watch::new(0L),
    frame_seq: 0L,
    cancel: @moonsync.CancelToken::new(),
  }
}

///|
/// Enqueue an event if not cancelled/closed/full.
pub fn[T] EventBus::emit(self : EventBus[T], ev : T) -> Bool {
  if self.cancel.is_cancelled() {
    return false
  }
  self.queue.try_send(ev)
}

///|
/// Drain up to `max` queued events in FIFO order.
pub fn[T] EventBus::drain(self : EventBus[T], max~ : Int32 = 64) -> Array[T] {
  self.queue.recv_batch(max)
}

///|
/// Advance the frame clock by one tick, notifying Watch subscribers.
pub fn[T] EventBus::tick_frame(self : EventBus[T]) -> Int64 {
  self.frame_seq += 1L
  self.frame_watch.send(self.frame_seq)
  self.frame_seq
}

///|
/// Return the latest frame number.
pub fn[T] EventBus::frame(self : EventBus[T]) -> Int64 {
  self.frame_seq
}

///|
/// Subscribe to frame-clock updates.
pub fn[T] EventBus::subscribe_frame(self : EventBus[T]) -> @chan.WatchRx[Int64] {
  self.frame_watch.subscribe()
}

///|
/// Cancel the bus and close its underlying queue.
pub fn[T] EventBus::cancel(self : EventBus[T]) -> Unit {
  self.cancel.cancel()
  self.queue.close()
}

///|
/// Return whether the bus has been cancelled.
pub fn[T] EventBus::is_cancelled(self : EventBus[T]) -> Bool {
  self.cancel.is_cancelled()
}

///|
pub impl[T] @moonsync.Closable for EventBus[T] with fn close_sync(self) {
  self.cancel()
}
