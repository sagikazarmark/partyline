import Worker from "./build/index.js";
import { withNamespaces } from "../../examples/namespaces.js";

export { TickChannel, LegacyChannel, RoomChannel } from "./build/index.js";
export default withNamespaces(Worker, {
  TICK_CHANNEL: "TickChannel",
  LEGACY_CHANNEL: "LegacyChannel",
  ROOM_CHANNEL: "RoomChannel",
});
