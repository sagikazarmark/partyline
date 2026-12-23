import Worker from "./build/index.js";
import { withNamespaces } from "../../namespaces.js";

export { ChatChannel } from "./build/index.js";
export default withNamespaces(Worker, { CHAT_CHANNEL: "ChatChannel" });
