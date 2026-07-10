#pragma once

#include <meta/object.h>
#include <common/intrusive_ptr.h>
#include <lua/state.h>
#include "clipperlib/clipper.h"
#include "clipperlib/clipper_offset.h"


namespace clipperlib {
#ifdef LUABIND_PARSE
        /// @luabind(module=clipperlib,prefix=ct)
        enum ClipType {
            ctNone,
            ctIntersection,
            ctUnion,
            ctDifference,
            ctXor
        };
        /// @luabind(module=clipperlib,prefix=pt)
        enum PathType {
            ptSubject,
            ptClip,
        };
        /// @luabind(module=clipperlib,prefix=fr)
        enum FillRule {
            frEvenOdd,
            frNonZero,
            frPositive,
            frNegative
        };
        /// @luabind(module=clipperlib,prefix=k)
        enum JoinType {
            kSquare,
            kRound,
            kMiter,
        };
        /// @luabind(module=clipperlib,prefix=k)
        enum EndType {
            kPolygon,
            kOpenJoined,
            kOpenButt,
            kOpenSquare,
            kOpenRound,
        };
#endif
}
namespace clipperlib_lua {





    /// @luabind(module=clipperlib,name=Path)
    class ClipperPath: public meta::object {
    	META_OBJECT
    private:
    	clipperlib::Path m_path;
    public:
        /// @luabind
    	ClipperPath();
    	~ClipperPath();
    	
        /// @luabind
    	void clear();
        /// @luabind
    	void add_point(lua_Integer x,lua_Integer y);
        /// @luabind
    	lua::multiret get_point(lua::state& l,lua_Integer idx);
        /// @luabind
    	static lua::multiret import(lua::state& l);
        /// @luabind(name=export)
    	lua::multiret do_export(lua::state& l);
        /// @luabind
    	lua::multiret nearest_point(lua::state& l);
        /// @luabind
    	lua_Integer size() const { return m_path.size(); }
    	void swap(clipperlib::Path& p) { m_path.swap(p); }
    	clipperlib::Path& get() { return m_path; }
        /// @luabind
    	lua::multiret _tostring(lua::state& l);
    };
    typedef common::intrusive_ptr<ClipperPath> ClipperPathPtr;

    /// @luabind(module=clipperlib)
    class Clipper : public meta::object {
    	META_OBJECT
    private:
    	clipperlib::Clipper m_clipper;
    public:
        /// @luabind
    	Clipper();
    	~Clipper();
    	
        /// @luabind
    	void clear();
        /// @luabind
    	void add_path(lua::state& l,const ClipperPathPtr& path);
        /// @luabind
    	void add_paths(lua::state& l);
        /// @luabind
    	lua::multiret execute(lua::state& l);

    	clipperlib::Clipper& get() { return m_clipper; }
    };
    typedef common::intrusive_ptr<Clipper> ClipperPtr;

    /// @luabind(module=clipperlib)
    class ClipperOffset : public meta::object {
    	META_OBJECT
    private:
    	clipperlib::ClipperOffset m_clipper;
    public:
        /// @luabind
    	ClipperOffset();
    	~ClipperOffset();

        /// @luabind
    	void clear();
        /// @luabind
    	void add_path(lua::state& l,const ClipperPathPtr& path);
        /// @luabind
    	void add_paths(lua::state& l);
        /// @luabind
    	lua::multiret execute(lua::state& l);

    	clipperlib::ClipperOffset& get() { return m_clipper; }
    };
    typedef common::intrusive_ptr<ClipperOffset> ClipperOffsetPtr;

}
