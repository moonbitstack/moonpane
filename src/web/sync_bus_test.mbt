///|
test "EventBus emit drain tick_frame and Closable" {
  let bus : @web.EventBus[String] = @web.EventBus::new(capacity=8)
  let rx = bus.subscribe_frame()
  assert_true(bus.emit("click"))
  assert_true(bus.emit("key"))
  assert_eq(bus.drain(max=8), ["click", "key"])
  assert_eq(bus.tick_frame(), 1L)
  assert_eq(bus.frame(), 1L)
  assert_eq(rx.changed(), Some(1L))
  assert_eq(rx.borrow(), 1L)
  @moonsync.Closable::close_sync(bus)
  assert_true(bus.is_cancelled())
  assert_false(bus.emit("after-close"))
}
